package com.techkadak.kadakstore

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.provider.AlarmClock
import android.app.role.RoleManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * MEEKU Assistant ka native hissa (v3.20.0): sunna/bolna
 * (AssistantVoiceEngine), torch, alarm, timer, battery, volume,
 * settings kholna, mic permission ki haalat.
 *
 * Floating bubble, wake word, default assistant aur Accessibility
 * phone-control bhi yahin se control hote hain (Rohit ka order
 * 2026-12-30) — sab opt-in hain, user khud ON kare tabhi chalte hain.
 */
class AssistantBridge(private val activity: Activity) {

    private var channel: MethodChannel? = null
    private val voice = AssistantVoiceEngine(activity.applicationContext)

    fun attach(messenger: BinaryMessenger) {
        val ch = MethodChannel(messenger, "com.techkadak.kadakstore/assistant")
        channel = ch
        voice.listener = object : AssistantVoiceEngine.Listener {
            override fun onListeningStarted() =
                ch.invokeMethod("onListening", null)
            override fun onPartial(text: String) =
                ch.invokeMethod("onPartial", text)
            override fun onResult(text: String) =
                ch.invokeMethod("onResult", text)
            override fun onError(message: String) =
                ch.invokeMethod("onVoiceError", message)
            override fun onSpeakingStarted() =
                ch.invokeMethod("onSpeakingStart", null)
            override fun onSpeakingDone() =
                ch.invokeMethod("onSpeakingDone", null)
        }
        ch.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "listen" -> {
                        if (!micGranted()) {
                            // Pehle permission maango, sunna tabhi shuru
                            // karo jab mil jaye — warna recognizer fail
                            // hota hai aur user ko samajh nahi aata.
                            requestPermission("mic")
                            ch.invokeMethod(
                                "onVoiceError",
                                "Mic permission pehle ON karo Aaku, " +
                                    "phir mic dabao. Neeche Permissions " +
                                    "mein Mic wala button hai."
                            )
                        } else {
                            voice.startListening()
                        }
                        result.success(null)
                    }
                    "requestPermission" -> {
                        val kind = call.argument<String>("kind") ?: "mic"
                        requestPermission(kind)
                        result.success(permissionGranted(kind))
                    }
                    "speak" -> {
                        voice.speak(call.argument<String>("text") ?: "")
                        result.success(null)
                    }
                    "stopSpeaking" -> {
                        voice.stopSpeaking()
                        result.success(null)
                    }
                    "torch" -> result.success(
                        setTorch(call.argument<Boolean>("on") == true)
                    )
                    "alarm" -> {
                        val hour = call.argument<Int>("hour") ?: 7
                        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                            putExtra(AlarmClock.EXTRA_HOUR, hour % 24)
                            putExtra(AlarmClock.EXTRA_MINUTES, 0)
                            putExtra(AlarmClock.EXTRA_MESSAGE, "MEEKU alarm")
                            putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                        }
                        result.success(startSafely(intent))
                    }
                    "timer" -> {
                        val minutes = call.argument<Int>("minutes") ?: 5
                        val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
                            putExtra(AlarmClock.EXTRA_LENGTH, minutes * 60)
                            putExtra(AlarmClock.EXTRA_MESSAGE, "MEEKU timer")
                            putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                        }
                        result.success(startSafely(intent))
                    }
                    "battery" -> result.success(batteryLevel())
                    "volume" -> {
                        adjustVolume(call.argument<Boolean>("up") == true)
                        result.success(null)
                    }
                    "openSettings" -> result.success(
                        openSettings(call.argument<String>("kind") ?: "app")
                    )
                    "permissionStatus" -> result.success(
                        mapOf(
                            "mic" to permissionGranted("mic"),
                            "notifications" to
                                permissionGranted("notifications"),
                            "camera" to permissionGranted("camera"),
                            "overlay" to Settings.canDrawOverlays(activity),
                            "accessibility" to
                                (AssistantAccessibilityService.instance != null),
                            "assistantRole" to isDefaultAssistant(),
                            "floating" to prefs().getBoolean("floating", false),
                            "wakeWord" to prefs().getBoolean("wake_word", false),
                            "voice" to voice.edgeVoice(),
                            "lastEngine" to voice.lastEngine
                        )
                    )
                    "setVoice" -> {
                        voice.setEdgeVoice(
                            call.argument<String>("voice")
                                ?: "en-IN-NeerjaExpressiveNeural"
                        )
                        result.success(voice.edgeVoice())
                    }
                    "setFloating" -> {
                        val on = call.argument<Boolean>("on") == true
                        prefs().edit().putBoolean("floating", on).apply()
                        if (on && Settings.canDrawOverlays(activity)) {
                            AssistantOverlayService.start(
                                activity,
                                prefs().getBoolean("wake_word", false)
                            )
                            result.success(true)
                        } else {
                            if (!on) AssistantOverlayService.stop(activity)
                            result.success(false)
                        }
                    }
                    "setWakeWord" -> {
                        val on = call.argument<Boolean>("on") == true
                        prefs().edit().putBoolean("wake_word", on).apply()
                        if (prefs().getBoolean("floating", false) &&
                            Settings.canDrawOverlays(activity)
                        ) {
                            AssistantOverlayService.start(activity, on)
                        }
                        result.success(on)
                    }
                    "openOverlaySettings" -> result.success(
                        startSafely(
                            Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                android.net.Uri.parse(
                                    "package:${activity.packageName}"
                                )
                            )
                        )
                    )
                    "openAccessibilitySettings" -> result.success(
                        startSafely(
                            Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                        )
                    )
                    "requestAssistantRole" -> result.success(
                        requestAssistantRole()
                    )
                    "phoneControl" -> {
                        val svc = AssistantAccessibilityService.instance
                        val action = call.argument<String>("action") ?: ""
                        result.success(
                            when (action) {
                                "back" -> svc?.goBack() ?: false
                                "home" -> svc?.goHome() ?: false
                                "recents" -> svc?.openRecents() ?: false
                                "scroll" -> svc?.scrollDown() ?: false
                                else -> false
                            }
                        )
                    }
                    "readScreen" -> result.success(
                        AssistantAccessibilityService.instance
                            ?.readScreenText() ?: ""
                    )
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("assistant_error", e.message, null)
            }
        }
    }

    private fun prefs() =
        activity.getSharedPreferences("assistant", Context.MODE_PRIVATE)

    private fun isDefaultAssistant(): Boolean {
        if (Build.VERSION.SDK_INT < 29) return false
        val rm = activity.getSystemService(RoleManager::class.java)
        return rm?.isRoleHeld(RoleManager.ROLE_ASSISTANT) == true
    }

    private fun requestAssistantRole(): Boolean {
        if (Build.VERSION.SDK_INT < 29) return false
        val rm = activity.getSystemService(RoleManager::class.java)
            ?: return false
        if (!rm.isRoleAvailable(RoleManager.ROLE_ASSISTANT)) return false
        if (rm.isRoleHeld(RoleManager.ROLE_ASSISTANT)) return true
        return startSafely(
            rm.createRequestRoleIntent(RoleManager.ROLE_ASSISTANT)
        )
    }

    private fun micGranted(): Boolean = permissionGranted("mic")

    private fun permissionName(kind: String): String? = when (kind) {
        "mic" -> Manifest.permission.RECORD_AUDIO
        "camera" -> Manifest.permission.CAMERA
        "notifications" ->
            if (Build.VERSION.SDK_INT >= 33) {
                Manifest.permission.POST_NOTIFICATIONS
            } else {
                null // Android 12 tak notification permission hoti hi nahi
            }
        else -> null
    }

    private fun permissionGranted(kind: String): Boolean {
        val name = permissionName(kind) ?: return true
        return ContextCompat.checkSelfPermission(activity, name) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun requestPermission(kind: String) {
        val name = permissionName(kind) ?: return
        if (!permissionGranted(kind)) {
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(name),
                REQ_PERMISSION
            )
        }
    }

    private fun startSafely(intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (e: Exception) {
        false
    }

    private fun setTorch(on: Boolean): Boolean = try {
        val cm = activity.getSystemService(Context.CAMERA_SERVICE)
            as CameraManager
        val id = cm.cameraIdList.firstOrNull { camId ->
            cm.getCameraCharacteristics(camId).get(
                android.hardware.camera2.CameraCharacteristics
                    .FLASH_INFO_AVAILABLE
            ) == true
        } ?: cm.cameraIdList.firstOrNull()
        if (id == null) {
            false
        } else {
            cm.setTorchMode(id, on)
            true
        }
    } catch (e: Exception) {
        // Kuch phones par bina CAMERA permission torch nahi jalti —
        // crash nahi, Dart taraf saaf message jayega.
        false
    }

    private fun batteryLevel(): Int? {
        val bm = activity.getSystemService(Context.BATTERY_SERVICE)
            as BatteryManager
        val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        return if (level in 0..100) level else null
    }

    private fun adjustVolume(up: Boolean) {
        val am = activity.getSystemService(Context.AUDIO_SERVICE)
            as AudioManager
        am.adjustStreamVolume(
            AudioManager.STREAM_MUSIC,
            if (up) AudioManager.ADJUST_RAISE else AudioManager.ADJUST_LOWER,
            AudioManager.FLAG_SHOW_UI
        )
    }

    private fun openSettings(kind: String): Boolean {
        val intent = when (kind) {
            "wifi" -> Intent(Settings.ACTION_WIFI_SETTINGS)
            "bluetooth" -> Intent(Settings.ACTION_BLUETOOTH_SETTINGS)
            else -> Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${activity.packageName}")
            )
        }
        return startSafely(intent)
    }

    companion object {
        private const val REQ_PERMISSION = 4711
    }
}
