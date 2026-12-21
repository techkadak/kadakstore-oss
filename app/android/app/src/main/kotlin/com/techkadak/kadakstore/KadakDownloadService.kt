package com.techkadak.kadakstore

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.ConcurrentHashMap

/**
 * Phase 3 (2026-12-21) — background download ka asal engine.
 *
 * Ye Android foreground service (dataSync) khud HTTP download karti hai,
 * isliye app background mein jaye ya recents se band ho jaye, download
 * chalta rehta hai. Dart DownloadManager upar ki parat hai: queue,
 * verify, install wahi sambhalta hai; transfer yahan hota hai.
 *
 * Sach ke niyam: progress/speed hamesha asal bytes se, nakli percent
 * kabhi nahi. Haalat SharedPreferences registry mein bhi rehti hai taaki
 * app dobara khulne par task reconcile ho sake.
 */
class KadakDownloadService : Service() {

    private class Task(
        val taskId: String,
        var appName: String,
        var url: String,
        var path: String,
        var totalBytes: Long,
        var wifiOnly: Boolean,
        var notifyEnabled: Boolean,
    ) {
        @Volatile var status: String = STATUS_QUEUED
        @Volatile var downloadedBytes: Long = 0
        @Volatile var speedBytesPerSec: Double = 0.0
        @Volatile var supportsRange: Boolean = true
        @Volatile var error: String? = null
        @Volatile var stopReason: String? = null // pause | cancel
        @Volatile var restartRequested: Boolean = false
        @Volatile var connection: HttpURLConnection? = null
        @Volatile var thread: Thread? = null
        var lastNotificationAt: Long = 0
        var lastPersistAt: Long = 0
        var updatedAt: Long = System.currentTimeMillis()
    }

    private val tasks = ConcurrentHashMap<String, Task>()
    private var wakeLock: PowerManager.WakeLock? = null
    private var connectivityManager: ConnectivityManager? = null
    private var foregroundTaskId: String? = null

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onCapabilitiesChanged(
            network: Network,
            capabilities: NetworkCapabilities,
        ) {
            onNetworkMaybeChanged()
        }

        override fun onLost(network: Network) {
            onNetworkMaybeChanged()
        }

        override fun onAvailable(network: Network) {
            onNetworkMaybeChanged()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        NotificationHelper.ensureChannels(this)
        loadRegistry()
        connectivityManager =
            getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
        try {
            connectivityManager?.registerDefaultNetworkCallback(networkCallback)
        } catch (_: Exception) {
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        val taskId = intent?.getStringExtra(EXTRA_TASK_ID)
        when (action) {
            ACTION_START -> {
                if (taskId != null) {
                    val task = tasks.getOrPut(taskId) {
                        Task(
                            taskId = taskId,
                            appName = intent.getStringExtra(EXTRA_APP_NAME) ?: "App",
                            url = intent.getStringExtra(EXTRA_URL) ?: "",
                            path = intent.getStringExtra(EXTRA_PATH) ?: "",
                            totalBytes = intent.getLongExtra(EXTRA_TOTAL_BYTES, 0),
                            wifiOnly = intent.getBooleanExtra(EXTRA_WIFI_ONLY, false),
                            notifyEnabled = intent.getBooleanExtra(EXTRA_NOTIFY, true),
                        )
                    }
                    // Resume par naye params laagu (mirror/url badla ho sakta hai).
                    intent.getStringExtra(EXTRA_APP_NAME)?.let { task.appName = it }
                    intent.getStringExtra(EXTRA_URL)?.let { if (it.isNotEmpty()) task.url = it }
                    intent.getStringExtra(EXTRA_PATH)?.let { if (it.isNotEmpty()) task.path = it }
                    val total = intent.getLongExtra(EXTRA_TOTAL_BYTES, 0)
                    if (total > 0) task.totalBytes = total
                    task.wifiOnly = intent.getBooleanExtra(EXTRA_WIFI_ONLY, task.wifiOnly)
                    task.notifyEnabled = intent.getBooleanExtra(EXTRA_NOTIFY, task.notifyEnabled)
                    startOrWait(task)
                }
            }
            ACTION_PAUSE -> taskId?.let { tasks[it]?.let { t -> pauseTask(t, "user") } }
            ACTION_RESUME -> taskId?.let { tasks[it]?.let { t -> startOrWait(t) } }
            ACTION_FORCE_START -> taskId?.let {
                tasks[it]?.let { t ->
                    t.wifiOnly = false
                    startOrWait(t)
                }
            }
            ACTION_CANCEL -> taskId?.let { tasks[it]?.let { t -> cancelTask(t) } }
            else -> {
                // System ne service dobara jagaya (START_STICKY): Wi-Fi
                // intezaar wale task phir se jaanch lo.
                tasks.values
                    .filter { it.status == STATUS_WAITING_WIFI }
                    .forEach { startOrWait(it) }
            }
        }
        // startForegroundService se aaye hon toh startForeground bulana
        // lazmi hai, chahe koi active task bacha ho ya na ho.
        refreshForeground(
            mustCallForeground = action == ACTION_START ||
                action == ACTION_RESUME ||
                action == ACTION_FORCE_START,
        )
        return START_STICKY
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        try {
            connectivityManager?.unregisterNetworkCallback(networkCallback)
        } catch (_: Exception) {
        }
        releaseWakeLock()
        persistRegistry()
        super.onDestroy()
    }

    // -----------------------------------------------------------------
    // Task haalat badalna
    // -----------------------------------------------------------------

    private fun startOrWait(task: Task) {
        if (task.status == STATUS_DOWNLOADING) {
            // Cancel/pause chal raha hai aur user ne turant resume
            // dabaa diya: rukte hi dobara shuru karna hai, resume
            // kho nahi jana chahiye.
            if (task.stopReason != null) task.restartRequested = true
            return
        }
        task.updatedAt = System.currentTimeMillis()
        task.stopReason = null
        task.error = null
        if (task.wifiOnly && !isOnWifiOrEthernet(this)) {
            task.status = STATUS_WAITING_WIFI
            task.speedBytesPerSec = 0.0
            task.downloadedBytes = existingFileBytes(task)
            emit(task, "waiting_wifi")
            persistRegistry()
            refreshForeground()
            return
        }
        task.status = STATUS_DOWNLOADING
        emit(task, "started")
        persistRegistry()
        refreshForeground()
        val thread = Thread { runDownload(task) }
        task.thread = thread
        thread.start()
    }

    private fun pauseTask(task: Task, reason: String) {
        if (reason == "wifi") {
            task.error = "Wi-Fi gaya — download pause ho gaya. Wi-Fi aane par Resume dabao."
        }
        task.updatedAt = System.currentTimeMillis()
        if (task.status == STATUS_DOWNLOADING) {
            task.stopReason = "pause"
            try {
                task.connection?.disconnect()
            } catch (_: Exception) {
            }
            // Thread khud status=paused karke event bhejega.
        } else if (task.status == STATUS_WAITING_WIFI || task.status == STATUS_QUEUED) {
            task.status = STATUS_PAUSED
            task.speedBytesPerSec = 0.0
            task.downloadedBytes = existingFileBytes(task)
            emit(task, "paused")
            persistRegistry()
            refreshForeground()
        }
    }

    private fun cancelTask(task: Task) {
        if (task.status == STATUS_DOWNLOADING) {
            task.stopReason = "cancel"
            try {
                task.connection?.disconnect()
            } catch (_: Exception) {
            }
            // Thread file mita kar cancelled event bhejega.
        } else {
            finishCancelled(task)
        }
    }

    private fun finishCancelled(task: Task) {
        task.updatedAt = System.currentTimeMillis()
        try {
            val f = File(task.path)
            if (f.exists()) f.delete()
        } catch (_: Exception) {
        }
        task.status = STATUS_CANCELLED
        task.downloadedBytes = 0
        task.speedBytesPerSec = 0.0
        cancelNotification(task)
        emit(task, "cancelled")
        persistRegistry()
        if (task.restartRequested) {
            task.restartRequested = false
            task.stopReason = null
            task.status = STATUS_QUEUED
            startOrWait(task)
            return
        }
        refreshForeground()
    }

    private fun onNetworkMaybeChanged() {
        val onWifi = isOnWifiOrEthernet(this)
        for (task in tasks.values) {
            if (task.wifiOnly && !onWifi && task.status == STATUS_DOWNLOADING) {
                pauseTask(task, "wifi")
            } else if (onWifi && task.status == STATUS_WAITING_WIFI) {
                startOrWait(task)
            }
        }
    }

    // -----------------------------------------------------------------
    // Asal HTTP transfer (Range resume + manual redirect)
    // -----------------------------------------------------------------

    private fun runDownload(task: Task) {
        acquireWakeLock()
        try {
            val file = File(task.path)
            file.parentFile?.mkdirs()
            var existing = if (file.exists()) file.length() else 0L
            task.downloadedBytes = existing

            // Storage jaanch: jagah kam ho toh pehle hi sach batao.
            if (task.totalBytes > 0) {
                val free = try {
                    android.os.StatFs(file.parentFile?.path ?: filesDir.path).availableBytes
                } catch (_: Exception) {
                    Long.MAX_VALUE
                }
                val needed = task.totalBytes - existing
                if (needed > 0 && free < needed + 32L * 1024 * 1024) {
                    failTask(
                        task,
                        "Phone mein jagah kam hai (${formatBytes(free)} khaali). Jagah khaali karke Retry dabao.",
                        retryable = false,
                    )
                    return
                }
            }

            var restartedFromZero = false
            while (true) {
                val result = transferOnce(task, file, existing)
                when (result) {
                    TransferResult.COMPLETED -> return
                    TransferResult.STOPPED -> return
                    TransferResult.RESTART_FROM_ZERO -> {
                        if (restartedFromZero) {
                            failTask(task, "Server ne file dobara shuru karne se mana kiya.", false)
                            return
                        }
                        restartedFromZero = true
                        try {
                            if (file.exists()) file.delete()
                        } catch (_: Exception) {
                        }
                        existing = 0
                    }
                }
            }
        } catch (e: Exception) {
            handleTransferException(task, e)
        } finally {
            task.thread = null
            task.connection = null
            if (tasks.values.none { it.status == STATUS_DOWNLOADING }) {
                releaseWakeLock()
            }
            refreshForeground()
        }
    }

    private enum class TransferResult { COMPLETED, STOPPED, RESTART_FROM_ZERO }

    private fun transferOnce(task: Task, file: File, existingIn: Long): TransferResult {
        var existing = existingIn
        var url = task.url
        var redirects = 0
        while (true) {
            val conn = (URL(url).openConnection() as HttpURLConnection).apply {
                instanceFollowRedirects = false
                connectTimeout = 20_000
                readTimeout = 30_000
                setRequestProperty("User-Agent", "KadakStore-OSS")
                if (existing > 0) setRequestProperty("Range", "bytes=$existing-")
            }
            task.connection = conn
            val code = conn.responseCode
            if (code in intArrayOf(301, 302, 303, 307, 308)) {
                val location = conn.getHeaderField("Location")
                conn.disconnect()
                if (location.isNullOrEmpty() || redirects >= 5) {
                    failTask(task, "Download link redirect mein atak gaya (HTTP $code).", true)
                    return TransferResult.STOPPED
                }
                url = URL(URL(url), location).toString()
                redirects++
                continue
            }
            if (code == 416) {
                conn.disconnect()
                // Range file ke aakhir se aage hai: file poori ho sakti hai.
                if (task.totalBytes > 0 && existing >= task.totalBytes) {
                    completeTask(task, existing)
                    return TransferResult.COMPLETED
                }
                return TransferResult.RESTART_FROM_ZERO
            }
            if (code != 200 && code != 206) {
                conn.disconnect()
                val retryable = code >= 500 || code == 408 || code == 429
                failTask(task, "Server ne HTTP $code diya — download nahi ho paya.", retryable)
                return TransferResult.STOPPED
            }

            val appending = code == 206 && existing > 0
            if (!appending && existing > 0) {
                // Server ne Range nahi maana; file shuru se likhi jayegi.
                existing = 0
            }
            val contentLength = conn.contentLengthLong
            val total = when {
                appending && contentLength > 0 -> existing + contentLength
                contentLength > 0 -> contentLength
                else -> task.totalBytes
            }
            if (total > 0) task.totalBytes = total
            task.supportsRange =
                (conn.getHeaderField("Accept-Ranges") ?: "").contains("bytes", true) || appending

            var received = existing
            var windowBytes = 0L
            var windowStart = System.currentTimeMillis()
            var lastEmit = 0L
            FileOutputStream(file, appending).use { out ->
                conn.inputStream.use { input ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        if (task.stopReason != null) break
                        val read = input.read(buffer)
                        if (read < 0) break
                        out.write(buffer, 0, read)
                        received += read
                        windowBytes += read
                        val now = System.currentTimeMillis()
                        if (now - lastEmit >= 250) {
                            val elapsed = now - windowStart
                            if (elapsed > 0) {
                                task.speedBytesPerSec = windowBytes * 1000.0 / elapsed
                            }
                            if (elapsed > 2000) {
                                windowBytes = 0
                                windowStart = now
                            }
                            task.downloadedBytes = received
                            emit(task, "progress")
                            updateNotificationThrottled(task)
                            persistRegistryThrottled(task)
                            lastEmit = now
                        }
                    }
                }
            }
            conn.disconnect()
            task.downloadedBytes = received
            task.speedBytesPerSec = 0.0

            when (task.stopReason) {
                "pause" -> {
                    task.status = STATUS_PAUSED
                    emit(task, "paused")
                    persistRegistry()
                    if (task.restartRequested) {
                        task.restartRequested = false
                        task.stopReason = null
                        startOrWait(task)
                    } else {
                        refreshForeground()
                    }
                    return TransferResult.STOPPED
                }
                "cancel" -> {
                    finishCancelled(task)
                    return TransferResult.STOPPED
                }
            }

            if (total > 0 && received < total) {
                failTask(
                    task,
                    "Connection beech mein toota (${formatBytes(received)} / ${formatBytes(total)}). Resume se aage badhega.",
                    retryable = true,
                )
                return TransferResult.STOPPED
            }
            completeTask(task, received)
            return TransferResult.COMPLETED
        }
    }

    private fun completeTask(task: Task, received: Long) {
        task.updatedAt = System.currentTimeMillis()
        task.status = STATUS_COMPLETED
        task.downloadedBytes = received
        if (task.totalBytes <= 0) task.totalBytes = received
        task.speedBytesPerSec = 0.0
        task.error = null
        emit(task, "completed")
        persistRegistry()
        refreshForeground()
        if (task.notifyEnabled) {
            postFinalNotification(
                task,
                "${task.appName} download poora",
                "KadakStore kholo — verify karke install ke liye taiyaar milega",
            )
        } else {
            cancelNotification(task)
        }
    }

    private fun failTask(task: Task, message: String, retryable: Boolean) {
        task.updatedAt = System.currentTimeMillis()
        task.status = STATUS_FAILED
        task.error = message
        task.speedBytesPerSec = 0.0
        task.downloadedBytes = existingFileBytes(task)
        emit(task, "failed", retryable = retryable)
        persistRegistry()
        refreshForeground()
        if (task.notifyEnabled) {
            postFinalNotification(task, "${task.appName} download fail", message)
        } else {
            cancelNotification(task)
        }
    }

    private fun handleTransferException(task: Task, e: Exception) {
        when (task.stopReason) {
            "pause" -> {
                task.status = STATUS_PAUSED
                task.speedBytesPerSec = 0.0
                task.downloadedBytes = existingFileBytes(task)
                emit(task, "paused")
                persistRegistry()
                if (task.restartRequested) {
                    task.restartRequested = false
                    task.stopReason = null
                    startOrWait(task)
                } else {
                    refreshForeground()
                }
            }
            "cancel" -> finishCancelled(task)
            else -> {
                val msg = when (e) {
                    is IOException -> "Network dikkat: ${e.message ?: "connection fail"}"
                    else -> e.message ?: "Download fail ho gaya"
                }
                failTask(task, msg, retryable = e is IOException)
            }
        }
    }

    private fun existingFileBytes(task: Task): Long = try {
        val f = File(task.path)
        if (f.exists()) f.length() else 0L
    } catch (_: Exception) {
        0L
    }

    // -----------------------------------------------------------------
    // Foreground notification + actions
    // -----------------------------------------------------------------

    private fun isActive(task: Task): Boolean =
        task.status == STATUS_DOWNLOADING || task.status == STATUS_WAITING_WIFI

    /**
     * Active task hai toh service foreground mein rahegi (pehle active
     * task ki notification ke saath). Koi active nahi bacha toh paused
     * task ki Resume wali notification chhod kar service band.
     */
    private fun refreshForeground(mustCallForeground: Boolean = false) {
        val active = tasks.values.filter { isActive(it) }
            .sortedBy { it.updatedAt }
        if (active.isEmpty()) {
            if (mustCallForeground && foregroundTaskId == null) {
                try {
                    val generic = NotificationCompat.Builder(
                        this,
                        NotificationHelper.CHANNEL_DOWNLOADS,
                    )
                        .setSmallIcon(android.R.drawable.stat_sys_download)
                        .setContentTitle("KadakStore downloads")
                        .setContentText("Koi download nahi chal raha")
                        .build()
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        startForeground(
                            999,
                            generic,
                            ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                        )
                    } else {
                        startForeground(999, generic)
                    }
                } catch (_: Exception) {
                }
            }
            try {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } catch (_: Exception) {
            }
            foregroundTaskId = null
            for (task in tasks.values) {
                if (task.status == STATUS_PAUSED) {
                    notify(task, buildNotification(task))
                }
            }
            stopSelf()
            return
        }
        val lead = active.first()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    notificationIdFor(lead.taskId),
                    buildNotification(lead),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                )
            } else {
                startForeground(notificationIdFor(lead.taskId), buildNotification(lead))
            }
            foregroundTaskId = lead.taskId
        } catch (_: Exception) {
            // Android ne background se foreground shuru karne se roka
            // (notification Resume par ho sakta hai). Sach wali
            // notification chhod do; app khulte hi Dart resume karega.
            postFinalNotification(
                lead,
                "${lead.appName} download ruka hai",
                "Resume karne ke liye KadakStore kholo",
            )
            if (lead.status == STATUS_DOWNLOADING) {
                lead.stopReason = "pause"
                try {
                    lead.connection?.disconnect()
                } catch (_: Exception) {
                }
            }
            stopSelf()
            return
        }
        // Baaki active tasks ki apni notification (actions ke saath).
        for (task in active.drop(1)) {
            notify(task, buildNotification(task))
        }
    }

    private fun updateNotificationThrottled(task: Task) {
        val now = System.currentTimeMillis()
        if (now - task.lastNotificationAt < 700) return
        task.lastNotificationAt = now
        if (!isActive(task)) return
        if (task.taskId == foregroundTaskId) {
            // Foreground notification update karne ka sahi tareeka
            // startForeground dobara bulana hai.
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    startForeground(
                        notificationIdFor(task.taskId),
                        buildNotification(task),
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                    )
                } else {
                    startForeground(notificationIdFor(task.taskId), buildNotification(task))
                }
            } catch (_: Exception) {
            }
        } else {
            notify(task, buildNotification(task))
        }
    }

    private fun buildNotification(task: Task): Notification {
        val pct = if (task.totalBytes > 0) {
            ((task.downloadedBytes * 100) / task.totalBytes).toInt().coerceIn(0, 100)
        } else {
            -1
        }
        val (title, text) = when (task.status) {
            STATUS_WAITING_WIFI -> Pair(
                "${task.appName} — Wi-Fi ka intezaar",
                "Wi-Fi milte hi download khud shuru hoga",
            )
            STATUS_PAUSED -> Pair(
                "${task.appName} paused",
                if (pct >= 0) {
                    "$pct% • ${formatBytes(task.downloadedBytes)} / ${formatBytes(task.totalBytes)}"
                } else {
                    formatBytes(task.downloadedBytes)
                },
            )
            else -> Pair(
                "Downloading ${task.appName}",
                if (pct >= 0) {
                    "$pct% • ${formatBytes(task.downloadedBytes)} / ${formatBytes(task.totalBytes)}" +
                        if (task.speedBytesPerSec > 0) {
                            " • ${formatBytes(task.speedBytesPerSec.toLong())}/s"
                        } else {
                            ""
                        }
                } else {
                    "${formatBytes(task.downloadedBytes)} download hua"
                },
            )
        }
        val builder = NotificationCompat.Builder(this, NotificationHelper.CHANNEL_DOWNLOADS)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(isActive(task))
            .setOnlyAlertOnce(true)
            .setContentIntent(launchPendingIntent(notificationIdFor(task.taskId)))
        when (task.status) {
            STATUS_DOWNLOADING -> {
                if (pct >= 0) builder.setProgress(100, pct, false)
                else builder.setProgress(0, 0, true)
                builder.addAction(0, "Pause", servicePendingIntent(ACTION_PAUSE, task, 1, foreground = false))
            }
            STATUS_WAITING_WIFI -> {
                builder.setProgress(0, 0, true)
                builder.addAction(
                    0,
                    "Mobile data par chalao",
                    servicePendingIntent(ACTION_FORCE_START, task, 2, foreground = true),
                )
            }
            STATUS_PAUSED -> {
                if (pct >= 0) builder.setProgress(100, pct, false)
                builder.addAction(0, "Resume", servicePendingIntent(ACTION_RESUME, task, 3, foreground = true))
            }
        }
        builder.addAction(0, "Cancel", servicePendingIntent(ACTION_CANCEL, task, 4, foreground = false))
        return builder.build()
    }

    private fun postFinalNotification(task: Task, title: String, text: String) {
        if (!NotificationHelper.hasNotificationPermission(this)) return
        NotificationHelper.ensureChannels(this)
        val notification = NotificationCompat.Builder(this, NotificationHelper.CHANNEL_DOWNLOADS)
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setContentIntent(launchPendingIntent(notificationIdFor(task.taskId)))
            .build()
        notify(task, notification)
    }

    private fun notify(task: Task, notification: Notification) {
        if (!NotificationHelper.hasNotificationPermission(this)) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(notificationIdFor(task.taskId), notification)
    }

    private fun cancelNotification(task: Task) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(notificationIdFor(task.taskId))
    }

    private fun launchPendingIntent(requestCode: Int): PendingIntent? {
        val intent = packageManager.getLaunchIntentForPackage(packageName) ?: return null
        return PendingIntent.getActivity(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun servicePendingIntent(
        action: String,
        task: Task,
        actionIndex: Int,
        foreground: Boolean,
    ): PendingIntent {
        val intent = Intent(this, KadakDownloadService::class.java).apply {
            this.action = action
            putExtra(EXTRA_TASK_ID, task.taskId)
        }
        val requestCode = notificationIdFor(task.taskId) * 10 + actionIndex
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return if (foreground && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            PendingIntent.getForegroundService(this, requestCode, intent, flags)
        } else {
            PendingIntent.getService(this, requestCode, intent, flags)
        }
    }

    // -----------------------------------------------------------------
    // WakeLock + registry persist + Dart events
    // -----------------------------------------------------------------

    private fun acquireWakeLock() {
        try {
            if (wakeLock?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "KadakStore:Download",
            ).apply {
                setReferenceCounted(false)
                acquire(6 * 60 * 60 * 1000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {
        }
        wakeLock = null
    }

    private fun persistRegistryThrottled(task: Task) {
        val now = System.currentTimeMillis()
        if (now - task.lastPersistAt < 2000) return
        task.lastPersistAt = now
        persistRegistry()
    }

    private fun persistRegistry() {
        try {
            val array = JSONArray()
            val sorted = tasks.values.sortedByDescending { it.updatedAt }
            // Registry sirf reconcile ke liye hai; purani finished
            // entries 30 se zyada nahi rakhte.
            var finishedKept = 0
            for (task in sorted) {
                val finished = task.status == STATUS_COMPLETED ||
                    task.status == STATUS_FAILED ||
                    task.status == STATUS_CANCELLED
                if (finished) {
                    finishedKept++
                    if (finishedKept > 30) continue
                }
                array.put(
                    JSONObject()
                        .put("taskId", task.taskId)
                        .put("appName", task.appName)
                        .put("url", task.url)
                        .put("path", task.path)
                        .put("totalBytes", task.totalBytes)
                        .put("downloadedBytes", task.downloadedBytes)
                        .put("wifiOnly", task.wifiOnly)
                        .put("notify", task.notifyEnabled)
                        .put("status", task.status)
                        .put("error", task.error ?: JSONObject.NULL)
                        .put("updatedAt", task.updatedAt),
                )
            }
            getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(PREFS_KEY, array.toString())
                .apply()
        } catch (_: Exception) {
        }
    }

    private fun loadRegistry() {
        for (entry in readRegistry(this)) {
            val taskId = entry["taskId"]?.toString() ?: continue
            if (tasks.containsKey(taskId)) continue
            val task = Task(
                taskId = taskId,
                appName = entry["appName"]?.toString() ?: "App",
                url = entry["url"]?.toString() ?: "",
                path = entry["path"]?.toString() ?: "",
                totalBytes = (entry["totalBytes"] as? Number)?.toLong() ?: 0,
                wifiOnly = entry["wifiOnly"] == true,
                notifyEnabled = entry["notify"] != false,
            )
            task.downloadedBytes =
                (entry["downloadedBytes"] as? Number)?.toLong() ?: 0
            task.error = entry["error"]?.toString()
            // Pichhle process ka "downloading" asal mein ruka hua hai —
            // paused sach hai, partial file se resume hoga.
            task.status = when (entry["status"]?.toString()) {
                STATUS_DOWNLOADING, STATUS_QUEUED -> STATUS_PAUSED
                STATUS_WAITING_WIFI -> STATUS_WAITING_WIFI
                STATUS_PAUSED -> STATUS_PAUSED
                STATUS_COMPLETED -> STATUS_COMPLETED
                STATUS_FAILED -> STATUS_FAILED
                STATUS_CANCELLED -> STATUS_CANCELLED
                else -> STATUS_PAUSED
            }
            tasks[taskId] = task
        }
    }

    private fun emit(task: Task, event: String, retryable: Boolean = false) {
        val map = mapOf<String, Any?>(
            "taskId" to task.taskId,
            "event" to event,
            "downloadedBytes" to task.downloadedBytes,
            "totalBytes" to task.totalBytes,
            "speedBytesPerSec" to task.speedBytesPerSec,
            "supportsRange" to task.supportsRange,
            "retryable" to retryable,
            "error" to task.error,
        )
        mainHandler.post {
            try {
                eventSink?.success(map)
            } catch (_: Exception) {
            }
        }
    }

    companion object {
        const val ACTION_START = "com.techkadak.kadakstore.download.START"
        const val ACTION_PAUSE = "com.techkadak.kadakstore.download.PAUSE"
        const val ACTION_RESUME = "com.techkadak.kadakstore.download.RESUME"
        const val ACTION_FORCE_START = "com.techkadak.kadakstore.download.FORCE_START"
        const val ACTION_CANCEL = "com.techkadak.kadakstore.download.CANCEL"

        private const val EXTRA_TASK_ID = "taskId"
        private const val EXTRA_APP_NAME = "appName"
        private const val EXTRA_URL = "url"
        private const val EXTRA_PATH = "path"
        private const val EXTRA_TOTAL_BYTES = "totalBytes"
        private const val EXTRA_WIFI_ONLY = "wifiOnly"
        private const val EXTRA_NOTIFY = "notify"

        const val STATUS_QUEUED = "queued"
        const val STATUS_DOWNLOADING = "downloading"
        const val STATUS_WAITING_WIFI = "waiting_wifi"
        const val STATUS_PAUSED = "paused"
        const val STATUS_COMPLETED = "completed"
        const val STATUS_FAILED = "failed"
        const val STATUS_CANCELLED = "cancelled"

        private const val PREFS_NAME = "kadak_download_registry"
        private const val PREFS_KEY = "tasks_json"

        private val mainHandler = Handler(Looper.getMainLooper())

        @Volatile
        private var instance: KadakDownloadService? = null

        /** MainActivity ka EventChannel sink; engine band ho toh null. */
        @Volatile
        var eventSink: EventChannel.EventSink? = null

        fun notificationIdFor(taskId: String): Int =
            (taskId.hashCode() and 0x7fffffff) % 90000 + 1000

        fun isOnWifiOrEthernet(context: Context): Boolean {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE)
                as? ConnectivityManager ?: return false
            val network = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(network) ?: return false
            return caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
        }

        /** Asal network haalat Dart ke liye. */
        fun networkInfo(context: Context): Map<String, Any?> {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE)
                as? ConnectivityManager
                ?: return mapOf("type" to "unknown", "metered" to false)
            val network = cm.activeNetwork
                ?: return mapOf("type" to "none", "metered" to false)
            val caps = cm.getNetworkCapabilities(network)
                ?: return mapOf("type" to "none", "metered" to false)
            val type = when {
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
                caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
                else -> "other"
            }
            val metered = !caps.hasCapability(
                NetworkCapabilities.NET_CAPABILITY_NOT_METERED,
            )
            return mapOf("type" to type, "metered" to metered)
        }

        /** Dart se download shuru/resume. */
        fun start(
            context: Context,
            taskId: String,
            appName: String,
            url: String,
            destPath: String,
            totalBytes: Long,
            wifiOnly: Boolean,
            notifyEnabled: Boolean,
        ): Map<String, Any?> {
            val intent = Intent(context, KadakDownloadService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_TASK_ID, taskId)
                putExtra(EXTRA_APP_NAME, appName)
                putExtra(EXTRA_URL, url)
                putExtra(EXTRA_PATH, destPath)
                putExtra(EXTRA_TOTAL_BYTES, totalBytes)
                putExtra(EXTRA_WIFI_ONLY, wifiOnly)
                putExtra(EXTRA_NOTIFY, notifyEnabled)
            }
            return try {
                ContextCompat.startForegroundService(context, intent)
                mapOf(
                    "started" to true,
                    "waitingForWifi" to (wifiOnly && !isOnWifiOrEthernet(context)),
                )
            } catch (e: Exception) {
                mapOf("started" to false, "reason" to (e.message ?: "fgs_not_allowed"))
            }
        }

        /** Pause/cancel Dart se. Service band ho toh registry par seedha. */
        fun sendAction(context: Context, action: String, taskId: String) {
            val intent = Intent(context, KadakDownloadService::class.java).apply {
                this.action = action
                putExtra(EXTRA_TASK_ID, taskId)
            }
            try {
                context.startService(intent)
            } catch (_: Exception) {
                // Service chal hi nahi rahi (paused task): registry +
                // file par seedha kaam karo taaki button jhootha na ho.
                offlineAction(context, action, taskId)
            }
        }

        private fun offlineAction(context: Context, action: String, taskId: String) {
            val entries = readRegistry(context).toMutableList()
            val idx = entries.indexOfFirst { it["taskId"]?.toString() == taskId }
            if (idx < 0) return
            val entry = entries[idx].toMutableMap()
            when (action) {
                ACTION_CANCEL -> {
                    val path = entry["path"]?.toString() ?: ""
                    try {
                        val f = File(path)
                        if (f.exists()) f.delete()
                    } catch (_: Exception) {
                    }
                    entry["status"] = STATUS_CANCELLED
                    entry["downloadedBytes"] = 0L
                    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                    nm.cancel(notificationIdFor(taskId))
                }
                ACTION_PAUSE -> entry["status"] = STATUS_PAUSED
                else -> return
            }
            entries[idx] = entry
            writeRegistry(context, entries)
        }

        fun readRegistry(context: Context): List<Map<String, Any?>> {
            return try {
                val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .getString(PREFS_KEY, null) ?: return emptyList()
                val array = JSONArray(raw)
                (0 until array.length()).map { i ->
                    val obj = array.getJSONObject(i)
                    mapOf<String, Any?>(
                        "taskId" to obj.optString("taskId"),
                        "appName" to obj.optString("appName"),
                        "url" to obj.optString("url"),
                        "path" to obj.optString("path"),
                        "totalBytes" to obj.optLong("totalBytes"),
                        "downloadedBytes" to obj.optLong("downloadedBytes"),
                        "wifiOnly" to obj.optBoolean("wifiOnly"),
                        "notify" to obj.optBoolean("notify", true),
                        "status" to obj.optString("status"),
                        "error" to if (obj.isNull("error")) null else obj.optString("error"),
                        "updatedAt" to obj.optLong("updatedAt"),
                    )
                }
            } catch (_: Exception) {
                emptyList()
            }
        }

        private fun writeRegistry(context: Context, entries: List<Map<String, Any?>>) {
            try {
                val array = JSONArray()
                for (entry in entries) {
                    val obj = JSONObject()
                    for ((k, v) in entry) obj.put(k, v ?: JSONObject.NULL)
                    array.put(obj)
                }
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putString(PREFS_KEY, array.toString())
                    .apply()
            } catch (_: Exception) {
            }
        }

        /** Dart ne finished task sambhal liya — registry se hatao. */
        fun ackTask(context: Context, taskId: String) {
            // Chal raha task map se mat hatao — thread anaath ho jayega
            // aur hati hui entry ki notification bhi aa sakti hai.
            val live = instance?.tasks?.get(taskId)
            if (live != null && live.status != STATUS_DOWNLOADING &&
                live.status != STATUS_WAITING_WIFI
            ) {
                instance?.tasks?.remove(taskId)
            }
            val entries = readRegistry(context)
                .filter { it["taskId"]?.toString() != taskId }
            writeRegistry(context, entries)
        }

        fun formatBytes(bytes: Long): String {
            if (bytes < 1024) return "$bytes B"
            val kb = bytes / 1024.0
            if (kb < 1024) return String.format("%.1f KB", kb)
            val mb = kb / 1024.0
            if (mb < 1024) return String.format("%.1f MB", mb)
            return String.format("%.2f GB", mb / 1024.0)
        }
    }
}
