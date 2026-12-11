package com.techkadak.kadakstore

import android.Manifest
import android.app.Activity
import android.app.role.RoleManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.AlarmClock
import android.provider.CalendarContract
import android.provider.ContactsContract
import android.provider.OpenableColumns
import android.provider.Settings
import android.speech.SpeechRecognizer
import android.util.Base64
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread
import kotlin.math.max

class AiAssistantBridge(
    private val activity: Activity,
    private val shizukuBridge: ShizukuBridge
) {

    companion object {
        private const val REQ_MIC = 9301
        private const val REQ_NOTIF = 9302
        private const val REQ_CONTACTS = 9303
        private const val REQ_MEDIA = 9304
        private const val REQ_PICK_IMAGE = 9310
        private const val REQ_PICK_DOCUMENT = 9311
        private const val REQ_ASSISTANT_ROLE = 9312
        private const val REQ_OVERLAY = 9313
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingPermCode: Int = 0
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingPickKind: String = ""
    private var pendingRoleOrOverlayResult: MethodChannel.Result? = null
    private var pendingRoleOrOverlayCode: Int = 0

    fun getPermissionsStatus(): Map<String, Any?> {
        val ctx = activity.applicationContext
        val mic = ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED
        val notif = NotificationHelper.hasNotificationPermission(ctx)
        val contacts = ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED
        val mediaGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED ||
                (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
                    ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED)
        } else {
            ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }

        val safCount = try {
            ctx.contentResolver.persistedUriPermissions.size
        } catch (_: Throwable) {
            0
        }

        return mapOf(
            "sdkInt" to Build.VERSION.SDK_INT,
            "release" to (Build.VERSION.RELEASE ?: ""),
            "microphone" to mic,
            "speechRecognition" to SpeechRecognizer.isRecognitionAvailable(ctx),
            "notifications" to notif,
            "foregroundService" to (mic && notif),
            "backgroundVoiceRunning" to AiVoiceForegroundService.isRunning,
            "media" to mediaGranted,
            "safFoldersCount" to safCount,
            "contacts" to contacts,
            "accessibility" to isAccessibilityEnabled(),
            "currentPackage" to KadakAccessibilityService.currentPackageName,
            "defaultAssistant" to isDefaultAssistant(),
            "voiceInteractionServiceReady" to RiddhiVoiceInteractionService.isServiceReady,
            "overlay" to Settings.canDrawOverlays(ctx),
            "overlayRunning" to RiddhiOverlayService.isShowing,
            "shizuku" to shizukuBridge.getStatus()
        )
    }

    private fun isDefaultAssistant(): Boolean {
        val ctx = activity.applicationContext
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val rm = ctx.getSystemService(RoleManager::class.java)
                if (rm != null && rm.isRoleAvailable(RoleManager.ROLE_ASSISTANT) && rm.isRoleHeld(RoleManager.ROLE_ASSISTANT)) {
                    return true
                }
            } catch (_: Throwable) {
            }
        }
        if (RiddhiVoiceInteractionService.isServiceReady) return true
        return try {
            val expected = ComponentName(ctx, RiddhiVoiceInteractionService::class.java).flattenToString()
            val cur = Settings.Secure.getString(ctx.contentResolver, "assistant") ?: ""
            cur == expected || cur.startsWith(ctx.packageName)
        } catch (_: Throwable) {
            false
        }
    }

    private fun isAccessibilityEnabled(): Boolean {
        if (KadakAccessibilityService.isConnected()) return true
        return try {
            val enabled = Settings.Secure.getString(
                activity.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: ""
            enabled.contains(activity.packageName, ignoreCase = true)
        } catch (_: Throwable) {
            false
        }
    }

    fun requestPermission(type: String, result: MethodChannel.Result) {
        when (type) {
            "microphone" -> {
                if (ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                    result.success(true)
                    return
                }
                pendingPermissionResult = result
                pendingPermCode = REQ_MIC
                ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.RECORD_AUDIO), REQ_MIC)
            }
            "notifications" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || NotificationHelper.hasNotificationPermission(activity)) {
                    result.success(true)
                    return
                }
                pendingPermissionResult = result
                pendingPermCode = REQ_NOTIF
                ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_NOTIF)
            }
            "contacts" -> {
                if (ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_CONTACTS) == PackageManager.PERMISSION_GRANTED) {
                    result.success(true)
                    return
                }
                pendingPermissionResult = result
                pendingPermCode = REQ_CONTACTS
                ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.READ_CONTACTS), REQ_CONTACTS)
            }
            "media" -> {
                val perms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    arrayOf(Manifest.permission.READ_MEDIA_IMAGES, Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    arrayOf(Manifest.permission.READ_MEDIA_IMAGES)
                } else {
                    arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
                }
                pendingPermissionResult = result
                pendingPermCode = REQ_MEDIA
                ActivityCompat.requestPermissions(activity, perms, REQ_MEDIA)
            }
            "accessibility" -> {
                val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                activity.startActivity(intent)
                result.success(true)
            }
            "app_settings" -> {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", activity.packageName, null)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                activity.startActivity(intent)
                result.success(true)
            }
            "assistant_role" -> {
                if (isDefaultAssistant()) {
                    result.success(true)
                    return
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    try {
                        val rm = activity.getSystemService(RoleManager::class.java)
                        if (rm != null && rm.isRoleAvailable(RoleManager.ROLE_ASSISTANT)) {
                            pendingRoleOrOverlayResult = result
                            pendingRoleOrOverlayCode = REQ_ASSISTANT_ROLE
                            activity.startActivityForResult(
                                rm.createRequestRoleIntent(RoleManager.ROLE_ASSISTANT),
                                REQ_ASSISTANT_ROLE
                            )
                            return
                        }
                    } catch (_: Throwable) {
                    }
                }
                openVoiceAssistantSystemSettings()
                result.success(isDefaultAssistant())
            }
            "assistant_settings" -> {
                openVoiceAssistantSystemSettings()
                result.success(true)
            }
            "overlay" -> {
                if (Settings.canDrawOverlays(activity)) {
                    result.success(true)
                    return
                }
                try {
                    pendingRoleOrOverlayResult = result
                    pendingRoleOrOverlayCode = REQ_OVERLAY
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:${activity.packageName}")
                    )
                    activity.startActivityForResult(intent, REQ_OVERLAY)
                } catch (_: Throwable) {
                    pendingRoleOrOverlayResult = null
                    pendingRoleOrOverlayCode = 0
                    result.success(false)
                }
            }
            else -> result.success(false)
        }
    }

    private fun openVoiceAssistantSystemSettings() {
        val candidates = listOf(
            Settings.ACTION_VOICE_INPUT_SETTINGS,
            "android.settings.ASSIST_GESTURE_SETTINGS",
            Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS,
            Settings.ACTION_SETTINGS
        )
        for (action in candidates) {
            try {
                activity.startActivity(Intent(action).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
                return
            } catch (_: Throwable) {
            }
        }
    }

    fun startFloatingOverlay(config: Map<String, Any?>?): Boolean {
        val ctx = activity.applicationContext
        if (!Settings.canDrawOverlays(ctx)) return false
        syncOverlayConfig(config, notifyRunningService = false)
        return try {
            val intent = Intent(ctx, RiddhiOverlayService::class.java).apply {
                action = RiddhiOverlayService.ACTION_SHOW
            }
            ContextCompat.startForegroundService(ctx, intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun stopFloatingOverlay(): Boolean {
        val ctx = activity.applicationContext
        return try {
            val intent = Intent(ctx, RiddhiOverlayService::class.java).apply {
                action = RiddhiOverlayService.ACTION_HIDE
            }
            ctx.startService(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun syncOverlayConfig(config: Map<String, Any?>?, notifyRunningService: Boolean = true): Boolean {
        if (config != null) {
            val prefs = activity.getSharedPreferences("riddhi_overlay_prefs", Context.MODE_PRIVATE)
            val editor = prefs.edit()
            (config["variantIndex"] as? Number)?.toInt()?.let { editor.putInt("variantIndex", it) }
            (config["glowIntensity"] as? Number)?.toFloat()?.let { editor.putFloat("glowIntensity", it) }
            (config["animSpeed"] as? Number)?.toFloat()?.let { editor.putFloat("animSpeed", it) }
            (config["transparency"] as? Number)?.toFloat()?.let { editor.putFloat("transparency", it) }
            editor.apply()
        }
        if (notifyRunningService && RiddhiOverlayService.isShowing) {
            try {
                val intent = Intent(activity.applicationContext, RiddhiOverlayService::class.java).apply {
                    action = RiddhiOverlayService.ACTION_UPDATE
                }
                activity.applicationContext.startService(intent)
            } catch (_: Throwable) {
            }
        }
        return true
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode == pendingPermCode && pendingPermissionResult != null) {
            val res = pendingPermissionResult
            pendingPermissionResult = null
            pendingPermCode = 0
            val granted = grantResults.isNotEmpty() && grantResults.any { it == PackageManager.PERMISSION_GRANTED }
            res?.success(granted)
            return true
        }
        return false
    }

    fun listInstalledLauncherApps(result: MethodChannel.Result) {
        thread {
            val apps = fetchLauncherAppsInternal()
            activity.runOnUiThread { result.success(apps) }
        }
    }

    private fun fetchLauncherAppsInternal(): List<Map<String, String>> {
        val pm = activity.packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val infos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }
        val seen = HashSet<String>()
        val list = mutableListOf<Map<String, String>>()
        for (ri in infos) {
            val pkg = ri.activityInfo?.packageName ?: continue
            if (!seen.add(pkg)) continue
            val label = ri.loadLabel(pm)?.toString()?.trim() ?: pkg
            list.add(mapOf("packageName" to pkg, "label" to label))
        }
        list.sortBy { it["label"]?.lowercase() ?: "" }
        return list
    }

    fun launchAppByQuery(query: String, result: MethodChannel.Result) {
        val clean = query.trim()
        if (clean.isEmpty()) {
            result.success(mapOf("ok" to false, "error" to "App name is empty."))
            return
        }
        thread {
            val apps = fetchLauncherAppsInternal()
            val match = resolveBestAppMatch(clean, apps)
            activity.runOnUiThread {
                if (match == null) {
                    result.success(
                        mapOf(
                            "ok" to false,
                            "error" to "Could not find an installed launcher app matching '$clean'."
                        )
                    )
                } else {
                    val pkg = match["packageName"]!!
                    val ok = InstalledAppsBridge.launchApp(activity.applicationContext, pkg)
                    result.success(
                        mapOf(
                            "ok" to ok,
                            "packageName" to pkg,
                            "label" to (match["label"] ?: pkg),
                            "error" to if (ok) null else "Android declined launching $pkg."
                        )
                    )
                }
            }
        }
    }

    private fun resolveBestAppMatch(query: String, apps: List<Map<String, String>>): Map<String, String>? {
        val q = query.lowercase().trim()
        if (q == "clock" || q == "alarm" || q == "timer" || q == "ghadi") {
            val clockCandidates = listOf(
                "com.android.deskclock",
                "com.google.android.deskclock",
                "com.sec.android.app.clockpackage",
                "com.oneplus.deskclock",
                "com.coloros.alarmclock",
                "com.asus.deskclock"
            )
            for (pkg in clockCandidates) {
                apps.firstOrNull { it["packageName"] == pkg }?.let { return it }
            }
            apps.firstOrNull {
                val lbl = it["label"]?.lowercase() ?: ""
                lbl.contains("clock") || lbl.contains("alarm")
            }?.let { return it }
        }
        val aliases = mapOf(
            "youtube" to "com.google.android.youtube",
            "yt" to "com.google.android.youtube",
            "youtube music" to "com.google.android.apps.youtube.music",
            "instagram" to "com.instagram.android",
            "insta" to "com.instagram.android",
            "whatsapp" to "com.whatsapp",
            "telegram" to "org.telegram.messenger",
            "chrome" to "com.android.chrome",
            "settings" to "com.android.settings",
            "play store" to "com.android.vending",
            "spotify" to "com.spotify.music",
            "kadakstore" to activity.packageName
        )
        val aliasPkg = aliases[q]
        if (aliasPkg != null) {
            apps.firstOrNull { it["packageName"] == aliasPkg }?.let { return it }
        }
        apps.firstOrNull { it["packageName"]?.equals(q, ignoreCase = true) == true }?.let { return it }
        apps.firstOrNull { it["label"]?.equals(q, ignoreCase = true) == true }?.let { return it }
        apps.firstOrNull { it["label"]?.lowercase()?.startsWith(q) == true }?.let { return it }
        return apps.firstOrNull {
            (it["label"]?.lowercase()?.contains(q) == true) ||
                (it["packageName"]?.lowercase()?.contains(q) == true)
        }
    }

    fun openAndroidSettings(section: String): Boolean {
        val action = when (section.lowercase()) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "display" -> Settings.ACTION_DISPLAY_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "storage" -> Settings.ACTION_INTERNAL_STORAGE_SETTINGS
            "accessibility" -> Settings.ACTION_ACCESSIBILITY_SETTINGS
            "battery" -> Intent.ACTION_POWER_USAGE_SUMMARY
            "apps" -> Settings.ACTION_APPLICATION_SETTINGS
            else -> Settings.ACTION_SETTINGS
        }
        return try {
            val i = Intent(action).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
            activity.startActivity(i)
            true
        } catch (_: Throwable) {
            try {
                activity.startActivity(Intent(Settings.ACTION_SETTINGS).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) })
                true
            } catch (_: Throwable) {
                false
            }
        }
    }

    fun setTimer(seconds: Int, label: String): Map<String, Any?> {
        if (seconds <= 0) return mapOf("ok" to false, "error" to "Timer seconds must be greater than zero.")
        return try {
            val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
                putExtra(AlarmClock.EXTRA_LENGTH, seconds)
                putExtra(AlarmClock.EXTRA_MESSAGE, label.ifBlank { "Kadak AI Timer" })
                putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            mapOf("ok" to true, "message" to "Opened Clock timer for ${seconds}s.")
        } catch (t: Throwable) {
            mapOf("ok" to false, "error" to (t.message ?: "No Clock app handled SET_TIMER intent."))
        }
    }

    fun createReminder(title: String, minutesFromNow: Int): Map<String, Any?> {
        val safeMinutes = minutesFromNow.coerceAtLeast(1)
        val begin = System.currentTimeMillis() + safeMinutes * 60_000L
        return try {
            val intent = Intent(Intent.ACTION_INSERT).apply {
                data = CalendarContract.Events.CONTENT_URI
                putExtra(CalendarContract.Events.TITLE, title.ifBlank { "Kadak AI Reminder" })
                putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, begin)
                putExtra(CalendarContract.EXTRA_EVENT_END_TIME, begin + 15 * 60_000L)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            mapOf("ok" to true, "message" to "Opened Calendar reminder for '$title'.")
        } catch (t: Throwable) {
            mapOf("ok" to false, "error" to (t.message ?: "Could not open Calendar reminder UI."))
        }
    }

    fun setAlarmIntent(hour: Int, minute: Int, label: String): Map<String, Any?> {
        return try {
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, hour.coerceIn(0, 23))
                putExtra(AlarmClock.EXTRA_MINUTES, minute.coerceIn(0, 59))
                putExtra(AlarmClock.EXTRA_MESSAGE, label.ifBlank { "Kadak AI Alarm" })
                putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            mapOf("ok" to true, "message" to "Opened Clock alarm setup for ${hour.toString().padStart(2, '0')}:${minute.toString().padStart(2, '0')}.")
        } catch (t: Throwable) {
            mapOf("ok" to false, "error" to (t.message ?: "No Clock app handled SET_ALARM intent."))
        }
    }

    fun executeAccessibilityAction(
        action: String,
        direction: String?,
        query: String?,
        text: String?,
        submit: Boolean,
        index: Int?,
        x: Double?,
        y: Double?,
        result: MethodChannel.Result
    ) {
        val service = KadakAccessibilityService.instance
        if (service == null) {
            result.success(
                mapOf(
                    "ok" to false,
                    "needsAccessibility" to true,
                    "error" to "Accessibility Service is disabled. Enable 'KadakStore AI Assistant Automation' in Accessibility Settings first."
                )
            )
            return
        }
        thread {
            val payload: Map<String, Any?> = when (action) {
                "global" -> {
                    val ok = service.performSystemAction(query ?: "back")
                    mapOf("ok" to ok, "error" to if (ok) null else "Failed global action '$query'.")
                }
                "scroll" -> {
                    val ok = service.performScroll(direction ?: "down")
                    mapOf("ok" to ok, "error" to if (ok) null else "No scrollable view responded to scroll '$direction'.")
                }
                "tap" -> {
                    val ok = service.tapElementByText(query ?: "")
                    mapOf("ok" to ok, "error" to if (ok) null else "Could not find clickable element matching '$query'.")
                }
                "tap_index" -> {
                    val idx = index ?: -1
                    val ok = service.tapElementByIndex(idx)
                    mapOf("ok" to ok, "error" to if (ok) null else "Element index #$idx was invalid or off-screen.")
                }
                "tap_xy" -> {
                    val ok = service.tapCoordinates((x ?: 0.0).toFloat(), (y ?: 0.0).toFloat())
                    mapOf("ok" to ok, "error" to if (ok) null else "Gesture tap failed at (${x ?: 0}, ${y ?: 0}).")
                }
                "input" -> {
                    val ok = service.inputTextAndOptionallySubmit(text ?: "", submit)
                    mapOf("ok" to ok, "error" to if (ok) null else "Could not locate search or text input field.")
                }
                "input_at_index" -> {
                    val ok = service.inputTextAtIndex(index ?: -1, text ?: "", submit)
                    mapOf("ok" to ok, "error" to if (ok) null else "Could not enter text into element #${index ?: -1}.")
                }
                "dump_ui" -> service.dumpInteractiveUiTree()
                "read_screen" -> service.readVisibleScreenSummary()
                else -> mapOf("ok" to false, "error" to "Unknown accessibility action '$action'.")
            }
            activity.runOnUiThread { result.success(payload) }
        }
    }

    fun searchInApp(appQuery: String, searchText: String, result: MethodChannel.Result) {
        val service = KadakAccessibilityService.instance
        if (service == null) {
            result.success(
                mapOf(
                    "ok" to false,
                    "needsAccessibility" to true,
                    "error" to "Multi-step in-app search requires Accessibility Service to be enabled."
                )
            )
            return
        }
        thread {
            val apps = fetchLauncherAppsInternal()
            val match = resolveBestAppMatch(appQuery, apps)
            if (match == null) {
                activity.runOnUiThread {
                    result.success(mapOf("ok" to false, "error" to "Installed app '$appQuery' was not found."))
                }
                return@thread
            }
            val pkg = match["packageName"]!!
            val label = match["label"] ?: pkg
            val launched = InstalledAppsBridge.launchApp(activity.applicationContext, pkg)
            if (!launched) {
                activity.runOnUiThread {
                    result.success(mapOf("ok" to false, "error" to "Failed to launch $label ($pkg)."))
                }
                return@thread
            }

            // Wait up to 4 seconds for target app window to appear
            val start = System.currentTimeMillis()
            while (System.currentTimeMillis() - start < 4000) {
                if (KadakAccessibilityService.currentPackageName == pkg) break
                Thread.sleep(250)
            }
            Thread.sleep(750)

            val typed = service.inputTextAndOptionallySubmit(searchText, submit = true)
            activity.runOnUiThread {
                result.success(
                    mapOf(
                        "ok" to typed,
                        "packageName" to pkg,
                        "label" to label,
                        "launched" to true,
                        "error" to if (typed) null else "$label opened, but an active search box could not be focused automatically."
                    )
                )
            }
        }
    }

    fun lookupContacts(query: String, result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_CONTACTS) != PackageManager.PERMISSION_GRANTED) {
            result.success(mapOf("ok" to false, "needsContactsPermission" to true, "error" to "Contacts permission is not granted."))
            return
        }
        thread {
            val matches = mutableListOf<Map<String, String>>()
            val cursor = activity.contentResolver.query(
                ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                arrayOf(
                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                    ContactsContract.CommonDataKinds.Phone.NUMBER
                ),
                "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ?",
                arrayOf("%${query.trim()}%"),
                null
            )
            cursor?.use { c ->
                val nameIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)
                val numIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
                while (c.moveToNext() && matches.size < 8) {
                    matches.add(
                        mapOf(
                            "name" to (c.getString(nameIdx) ?: ""),
                            "phone" to (c.getString(numIdx) ?: "")
                        )
                    )
                }
            }
            activity.runOnUiThread {
                result.success(mapOf("ok" to true, "contacts" to matches))
            }
        }
    }

    fun pickAttachment(kind: String, result: MethodChannel.Result) {
        pendingPickResult = result
        pendingPickKind = kind
        val reqCode = if (kind == "image") REQ_PICK_IMAGE else REQ_PICK_DOCUMENT
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = if (kind == "image") "image/*" else "*/*"
            if (kind != "image") {
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf(
                        "text/*",
                        "application/json",
                        "application/xml",
                        "application/pdf",
                        "application/csv"
                    )
                )
            }
        }
        activity.startActivityForResult(intent, reqCode)
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == pendingRoleOrOverlayCode && pendingRoleOrOverlayResult != null) {
            val res = pendingRoleOrOverlayResult
            val code = pendingRoleOrOverlayCode
            pendingRoleOrOverlayResult = null
            pendingRoleOrOverlayCode = 0
            val ok = when (code) {
                REQ_ASSISTANT_ROLE -> isDefaultAssistant() || resultCode == Activity.RESULT_OK
                REQ_OVERLAY -> Settings.canDrawOverlays(activity)
                else -> false
            }
            res?.success(ok)
            return true
        }
        if (requestCode != REQ_PICK_IMAGE && requestCode != REQ_PICK_DOCUMENT) return false
        val res = pendingPickResult ?: return true
        val kind = pendingPickKind
        pendingPickResult = null
        pendingPickKind = ""
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri == null) {
            res.success(null)
            return true
        }
        thread {
            val payload = readPickedAttachment(uri, kind)
            activity.runOnUiThread { res.success(payload) }
        }
        return true
    }

    private fun readPickedAttachment(uri: Uri, kind: String): Map<String, Any?> {
        val resolver = activity.contentResolver
        val mime = resolver.getType(uri) ?: if (kind == "image") "image/jpeg" else "application/octet-stream"
        var name = "attachment"
        var size = 0L
        resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val nIdx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sIdx = c.getColumnIndex(OpenableColumns.SIZE)
                if (nIdx >= 0) name = c.getString(nIdx) ?: name
                if (sIdx >= 0) size = c.getLong(sIdx)
            }
        }

        return if (mime.startsWith("image/")) {
            val rawBytes = resolver.openInputStream(uri)?.use { it.readBytes() } ?: ByteArray(0)
            val bitmap = BitmapFactory.decodeByteArray(rawBytes, 0, rawBytes.size)
            val encodedBytes = if (bitmap != null) {
                val maxDim = max(bitmap.width, bitmap.height)
                val scaled = if (maxDim > 1280) {
                    val ratio = 1280f / maxDim.toFloat()
                    Bitmap.createScaledBitmap(
                        bitmap,
                        (bitmap.width * ratio).toInt().coerceAtLeast(1),
                        (bitmap.height * ratio).toInt().coerceAtLeast(1),
                        true
                    )
                } else {
                    bitmap
                }
                val out = ByteArrayOutputStream()
                scaled.compress(Bitmap.CompressFormat.JPEG, 84, out)
                out.toByteArray()
            } else {
                rawBytes
            }
            mapOf(
                "kind" to "image",
                "name" to name,
                "mimeType" to "image/jpeg",
                "sizeBytes" to encodedBytes.size,
                "base64Data" to Base64.encodeToString(encodedBytes, Base64.NO_WRAP)
            )
        } else {
            val rawBytes = resolver.openInputStream(uri)?.use { input ->
                val buf = ByteArray(48 * 1024)
                val read = input.read(buf)
                if (read > 0) buf.copyOf(read) else ByteArray(0)
            } ?: ByteArray(0)
            val textContent = if (
                mime.startsWith("text/") ||
                mime.contains("json") ||
                mime.contains("xml") ||
                mime.contains("csv") ||
                name.endsWith(".md", true) ||
                name.endsWith(".txt", true) ||
                name.endsWith(".dart", true) ||
                name.endsWith(".kt", true) ||
                name.endsWith(".py", true) ||
                name.endsWith(".js", true) ||
                name.endsWith(".json", true)
            ) {
                rawBytes.toString(Charsets.UTF_8)
            } else {
                "[Binary document attached: $name ($mime, ${size} bytes). Plain-text preview is unavailable for binary PDFs/archives on-device without a multimodal PDF model.]"
            }
            mapOf(
                "kind" to "document",
                "name" to name,
                "mimeType" to mime,
                "sizeBytes" to size,
                "textPreview" to textContent.take(24_000)
            )
        }
    }
}
