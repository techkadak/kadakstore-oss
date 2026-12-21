package com.techkadak.kadakstore

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel

/**
 * Phase 6 native bridge for the first-time permission setup screen.
 *
 * Sirf asal zaroori permission:
 *  - Install Unknown Apps (system screen se milti hai, runtime prompt nahi)
 *  - Notifications (Android 13+ runtime; usse pehle applicable hi nahi)
 *  - Photos/Videos/Audio (sirf Phone Cleaner ke liye)
 *
 * Storage permission yahan jaan-boojh kar nahi hai — downloads app ke
 * apne folder / Downloads/KadakStore mein jaate hain, uske liye
 * storage permission chahiye hi nahi.
 *
 * Har request ka asal result Dart ko wapas milta hai (purana
 * fire-and-forget notification request toggle ko nakli "on" dikha
 * sakta tha). Permanent-deny pehchan ke liye shouldShowRationale
 * bhejta hai; "pehle maanga tha" Dart persist karta hai.
 */
class PermissionBridge(private val activity: Activity) {

    companion object {
        const val REQ_SETUP_PERMISSIONS = 4601
    }

    private var pendingResult: MethodChannel.Result? = null

    private fun isGranted(permission: String): Boolean =
        ContextCompat.checkSelfPermission(activity, permission) ==
            PackageManager.PERMISSION_GRANTED

    private fun rationale(permission: String): Boolean =
        ActivityCompat.shouldShowRequestPermissionRationale(activity, permission)

    private fun mediaPermissions(): List<String> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            listOf(
                Manifest.permission.READ_MEDIA_IMAGES,
                Manifest.permission.READ_MEDIA_VIDEO,
                Manifest.permission.READ_MEDIA_AUDIO
            )
        } else {
            listOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }

    /** Teeno permission ki asal haalat ek map mein. */
    fun status(): Map<String, Any?> {
        val sdk = Build.VERSION.SDK_INT

        val installApplicable = sdk >= Build.VERSION_CODES.O
        val installGranted = if (installApplicable) {
            activity.packageManager.canRequestPackageInstalls()
        } else {
            true
        }

        val notifApplicable = sdk >= Build.VERSION_CODES.TIRAMISU
        val notifGranted = if (notifApplicable) {
            isGranted(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            true
        }

        val mediaPerms = mediaPermissions()
        val mediaGrantedCount = mediaPerms.count { isGranted(it) }
        val visualPartial = sdk >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
            isGranted(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)
        val mediaGranted = mediaGrantedCount == mediaPerms.size
        val mediaPartial = !mediaGranted &&
            (mediaGrantedCount > 0 || visualPartial)

        return mapOf(
            "sdkInt" to sdk,
            "installUnknownApps" to mapOf(
                "granted" to installGranted,
                "applicable" to installApplicable,
                "shouldShowRationale" to false
            ),
            "notifications" to mapOf(
                "granted" to notifGranted,
                "applicable" to notifApplicable,
                "shouldShowRationale" to if (notifApplicable) {
                    rationale(Manifest.permission.POST_NOTIFICATIONS)
                } else {
                    false
                }
            ),
            "mediaLibrary" to mapOf(
                "granted" to mediaGranted,
                "partial" to mediaPartial,
                "applicable" to true,
                "shouldShowRationale" to mediaPerms.any { rationale(it) }
            )
        )
    }

    /**
     * Runtime permission maango aur asal result ke baad poori status
     * wapas do. kind: "notifications" | "mediaLibrary".
     * Install Unknown Apps yahan se nahi milti — uski system screen
     * ApkInstaller.openInstallPermissionSettings kholta hai.
     */
    fun request(kind: String, result: MethodChannel.Result) {
        val perms: List<String> = when (kind) {
            "notifications" ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    listOf(Manifest.permission.POST_NOTIFICATIONS)
                } else {
                    emptyList()
                }
            "mediaLibrary" -> mediaPermissions()
            else -> emptyList()
        }
        val missing = perms.filter { !isGranted(it) }
        if (missing.isEmpty()) {
            result.success(status())
            return
        }
        if (pendingResult != null) {
            // Ek prompt pehle se khula hai — dusra stack nahi karte,
            // asal haalat hi wapas bhej dete hain.
            result.success(status())
            return
        }
        pendingResult = result
        ActivityCompat.requestPermissions(
            activity,
            missing.toTypedArray(),
            REQ_SETUP_PERMISSIONS
        )
    }

    /** Returns true when the result belonged to this bridge. */
    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQ_SETUP_PERMISSIONS) return false
        val res = pendingResult
        pendingResult = null
        res?.success(status())
        return true
    }

    /** Permanent deny ke baad ka raasta: app ki Settings screen. */
    fun openAppSettings(): Boolean {
        return try {
            val intent = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${activity.packageName}")
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
