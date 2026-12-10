package com.techkadak.kadakstore

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.plugin.common.EventChannel
import java.io.File
import java.io.FileInputStream
import java.util.zip.ZipInputStream

class ApkInstaller(private val context: Context) : EventChannel.StreamHandler {

    private var eventSink: EventChannel.EventSink? = null
    private var receiver: BroadcastReceiver? = null

    fun canRequestPackageInstalls(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    fun openInstallPermissionSettings(activity: Activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}")
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
        }
    }

    fun installApk(activity: Activity, filePath: String): Map<String, Any?> {
        val file = File(filePath)
        if (!file.exists()) {
            return mapOf("started" to false, "reason" to "file_not_found")
        }
        if (!canRequestPackageInstalls()) {
            openInstallPermissionSettings(activity)
            return mapOf("started" to false, "reason" to "permission_required")
        }

        // #32: Split-APK (.apks / .xapk) session installer
        val lower = file.name.lowercase()
        if (lower.endsWith(".apks") || lower.endsWith(".xapk")) {
            return installSplitBundle(activity, file)
        }

        val apkUri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            file
        )
        val installIntent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(apkUri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(installIntent)
        return mapOf("started" to true, "reason" to "installer_launched")
    }

    private fun installSplitBundle(activity: Activity, file: File): Map<String, Any?> {
        return try {
            val installer = context.packageManager.packageInstaller
            val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
            val sessionId = installer.createSession(params)
            val session = installer.openSession(sessionId)
            var apkCount = 0
            ZipInputStream(FileInputStream(file)).use { zip ->
                var entry = zip.nextEntry
                while (entry != null) {
                    if (!entry.isDirectory && entry.name.lowercase().endsWith(".apk")) {
                        apkCount++
                        val safeName = "split_$apkCount.apk"
                        session.openWrite(safeName, 0, -1).use { out ->
                            zip.copyTo(out)
                            session.fsync(out)
                        }
                    }
                    entry = zip.nextEntry
                }
            }
            if (apkCount == 0) {
                session.abandon()
                return mapOf("started" to false, "reason" to "no_apk_splits_found")
            }
            val intent = Intent(context, MainActivity::class.java).apply {
                action = "com.techkadak.kadakstore.INSTALL_SESSION"
            }
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val statusIntent = PendingIntent.getActivity(activity, sessionId, intent, flags)
            session.commit(statusIntent.intentSender)
            mapOf("started" to true, "reason" to "split_session_started", "splits" to apkCount)
        } catch (e: Exception) {
            mapOf("started" to false, "reason" to (e.message ?: "split_install_failed"))
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addDataScheme("package")
        }
        receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                val pkg = intent?.data?.schemeSpecificPart ?: return
                val action = when (intent.action) {
                    Intent.ACTION_PACKAGE_ADDED -> "installed"
                    Intent.ACTION_PACKAGE_REPLACED -> "updated"
                    Intent.ACTION_PACKAGE_REMOVED -> "removed"
                    else -> return
                }
                eventSink?.success(mapOf("packageName" to pkg, "event" to action))
            }
        }
        ContextCompat.registerReceiver(
            context,
            receiver,
            filter,
            ContextCompat.RECEIVER_EXPORTED
        )
    }

    override fun onCancel(arguments: Any?) {
        receiver?.let {
            try {
                context.unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        receiver = null
        eventSink = null
    }
}
