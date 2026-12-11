package com.techkadak.kadakstore

import android.content.Intent
import android.os.Build
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private lateinit var apkInstaller: ApkInstaller
    private lateinit var cleanerBridge: CleanerBridge
    private lateinit var shizukuBridge: ShizukuBridge
    private lateinit var aiVoiceBridge: AiVoiceBridge
    private lateinit var aiAssistantBridge: AiAssistantBridge
    private var pendingAssistantLaunch: Map<String, Any?>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        apkInstaller = ApkInstaller(applicationContext)
        cleanerBridge = CleanerBridge(this)
        shizukuBridge = ShizukuBridge(applicationContext).also { it.attachListeners() }
        aiVoiceBridge = AiVoiceBridge(applicationContext).also { it.attach() }
        aiAssistantBridge = AiAssistantBridge(this, shizukuBridge)
        NotificationHelper.ensureChannels(applicationContext)
        pendingAssistantLaunch = extractRiddhiLaunchPayload(intent)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/install_events"
        ).setStreamHandler(apkInstaller)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/cleaner_events"
        ).setStreamHandler(cleanerBridge)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/ai_voice_events"
        ).setStreamHandler(aiVoiceBridge)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/platform"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceSdk" -> result.success(Build.VERSION.SDK_INT)
                "getDeviceInfo" -> result.success(
                    mapOf(
                        "sdkInt" to Build.VERSION.SDK_INT,
                        "supportedAbis" to Build.SUPPORTED_ABIS.toList(),
                        "manufacturer" to (Build.MANUFACTURER ?: ""),
                        "model" to (Build.MODEL ?: "")
                    )
                )
                "getAvailableStorageBytes" -> {
                    val path = applicationContext.getExternalFilesDir(null)?.path ?: applicationContext.filesDir.path
                    val stat = StatFs(path)
                    result.success(stat.availableBytes)
                }
                "isShizukuInstalled" -> {
                    val installed = try {
                        packageManager.getPackageInfo("moe.shizuku.privileged.api", 0)
                        true
                    } catch (_: Exception) {
                        false
                    }
                    result.success(installed)
                }
                "canInstallPackages" -> result.success(apkInstaller.canRequestPackageInstalls())
                "openInstallPermissionSettings" -> {
                    apkInstaller.openInstallPermissionSettings(this)
                    result.success(true)
                }
                "inspectApk" -> {
                    val path = call.argument<String>("path") ?: ""
                    val expectedSha = call.argument<String>("expectedSha256")
                    Thread {
                        val info = ApkInspector.inspectApk(applicationContext, path, expectedSha)
                        runOnUiThread { result.success(info) }
                    }.start()
                }
                "installApk" -> {
                    val path = call.argument<String>("path") ?: ""
                    result.success(apkInstaller.installApk(this, path))
                }
                "getInstalledPackages" -> {
                    val hints = call.argument<List<String>>("packageHints") ?: emptyList()
                    Thread {
                        val packages = InstalledAppsBridge.getInstalledPackages(applicationContext, hints)
                        runOnUiThread { result.success(packages) }
                    }.start()
                }
                "launchApp" -> {
                    val pkg = call.argument<String>("packageName") ?: ""
                    result.success(InstalledAppsBridge.launchApp(applicationContext, pkg))
                }
                "getSelfInstallInfo" -> result.success(SelfUpdateBridge.getSelfInstallInfo(applicationContext))
                "checkPlayUpdate" -> SelfUpdateBridge.checkPlayInAppUpdate(this, result)
                "startPlayUpdate" -> {
                    val immediate = call.argument<Boolean>("immediate") ?: false
                    SelfUpdateBridge.startPlayInAppUpdate(this, immediate, result)
                }
                "hasNotificationPermission" -> result.success(NotificationHelper.hasNotificationPermission(applicationContext))
                "requestNotificationPermission" -> {
                    NotificationHelper.requestNotificationPermission(this)
                    result.success(true)
                }
                "showDownloadNotification" -> {
                    val id = call.argument<Int>("id") ?: 1001
                    val title = call.argument<String>("title") ?: "Downloading"
                    val subtitle = call.argument<String>("subtitle") ?: ""
                    val progress = call.argument<Int>("progress") ?: 0
                    val ongoing = call.argument<Boolean>("ongoing") ?: true
                    NotificationHelper.showDownloadProgress(applicationContext, id, title, subtitle, progress, ongoing)
                    result.success(true)
                }
                "cancelDownloadNotification" -> {
                    val id = call.argument<Int>("id") ?: 1001
                    NotificationHelper.cancelNotification(applicationContext, id)
                    result.success(true)
                }

                // ---- Phone Cleaner Bridge ----
                "cleanerStorageOverview" -> cleanerBridge.getStorageOverview(result)
                "cleanerPermissionStatus" -> result.success(cleanerBridge.getPermissionStatus())
                "cleanerRequestMediaPermissions" -> {
                    val types = call.argument<List<String>>("types") ?: listOf("images", "videos", "audio")
                    cleanerBridge.requestMediaPermissions(types, result)
                }
                "cleanerPickSafFolder" -> cleanerBridge.pickSafFolder(result)
                "cleanerRevokeSafFolder" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    result.success(cleanerBridge.revokeSafFolder(uri))
                }
                "cleanerOpenAppSettings" -> {
                    cleanerBridge.openAppStorageSettings()
                    result.success(true)
                }
                "cleanerOpenSystemStorage" -> result.success(cleanerBridge.openSystemStorageScreen())
                "cleanerOpenSystemDownloads" -> result.success(cleanerBridge.openSystemDownloads())
                "cleanerOpenFile" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val mime = call.argument<String>("mimeType")
                    result.success(cleanerBridge.openFileInSystem(uri, mime))
                }
                "cleanerStartScan" -> cleanerBridge.startFullScan(result)
                "cleanerCancelScan" -> {
                    cleanerBridge.cancelScan()
                    result.success(true)
                }
                "cleanerGetThumbnail" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val maxPx = call.argument<Int>("maxPx") ?: 192
                    cleanerBridge.getMediaThumbnail(uri, maxPx, result)
                }
                "cleanerDeleteItems" -> {
                    val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                    cleanerBridge.deleteItems(items, result)
                }

                // ---- AI Assistant, Voice & Device Automation Bridge ----
                "aiGetPermissionsStatus" -> result.success(aiAssistantBridge.getPermissionsStatus())
                "aiRequestPermission" -> {
                    val type = call.argument<String>("type") ?: ""
                    aiAssistantBridge.requestPermission(type, result)
                }
                "shizukuStatus" -> result.success(shizukuBridge.getStatus())
                "shizukuRequestPermission" -> shizukuBridge.requestPermission(result)
                "shizukuOpenApp" -> result.success(shizukuBridge.openShizukuApp())
                "aiVoiceAvailable" -> result.success(aiVoiceBridge.isSpeechRecognitionAvailable())
                "aiVoiceGetVoices" -> aiVoiceBridge.getAvailableVoices(result)
                "aiVoiceStartListening" -> {
                    val locale = call.argument<String>("locale")
                    aiVoiceBridge.startListening(locale, result)
                }
                "aiVoiceStopListening" -> {
                    aiVoiceBridge.stopListening()
                    result.success(true)
                }
                "aiVoiceCancelListening" -> {
                    aiVoiceBridge.cancelListening()
                    result.success(true)
                }
                "aiVoiceSpeak" -> {
                    val text = call.argument<String>("text") ?: ""
                    val locale = call.argument<String>("locale")
                    val voiceName = call.argument<String>("voiceName")
                    val rate = call.argument<Double>("rate") ?: 1.0
                    val pitch = call.argument<Double>("pitch") ?: 1.0
                    aiVoiceBridge.speak(text, locale, voiceName, rate, pitch, result)
                }
                "aiVoiceStopSpeaking" -> {
                    aiVoiceBridge.stopSpeaking(interrupted = true)
                    result.success(true)
                }
                "aiVoiceSetForegroundSession" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val status = call.argument<String>("status")
                    result.success(aiVoiceBridge.setBackgroundVoiceSession(enabled, status))
                }
                "aiListInstalledApps" -> aiAssistantBridge.listInstalledLauncherApps(result)
                "aiLaunchAppByQuery" -> {
                    val query = call.argument<String>("query") ?: ""
                    aiAssistantBridge.launchAppByQuery(query, result)
                }
                "aiOpenAndroidSettings" -> {
                    val section = call.argument<String>("section") ?: "main"
                    result.success(aiAssistantBridge.openAndroidSettings(section))
                }
                "aiSetTimer" -> {
                    val seconds = call.argument<Int>("seconds") ?: 0
                    val label = call.argument<String>("label") ?: "Kadak AI Timer"
                    result.success(aiAssistantBridge.setTimer(seconds, label))
                }
                "aiSetAlarm" -> {
                    val hour = call.argument<Int>("hour") ?: 7
                    val minute = call.argument<Int>("minute") ?: 0
                    val label = call.argument<String>("label") ?: "Kadak AI Alarm"
                    result.success(aiAssistantBridge.setAlarmIntent(hour, minute, label))
                }
                "aiCreateReminder" -> {
                    val title = call.argument<String>("title") ?: "Reminder"
                    val minutes = call.argument<Int>("minutesFromNow") ?: 30
                    result.success(aiAssistantBridge.createReminder(title, minutes))
                }
                "aiAccessibilityAction" -> {
                    val action = call.argument<String>("action") ?: ""
                    val direction = call.argument<String>("direction")
                    val query = call.argument<String>("query")
                    val text = call.argument<String>("text")
                    val submit = call.argument<Boolean>("submit") ?: false
                    val index = call.argument<Int>("index")
                    val x = call.argument<Number>("x")?.toDouble()
                    val y = call.argument<Number>("y")?.toDouble()
                    aiAssistantBridge.executeAccessibilityAction(action, direction, query, text, submit, index, x, y, result)
                }
                "aiSearchInApp" -> {
                    val appQuery = call.argument<String>("appQuery") ?: ""
                    val searchText = call.argument<String>("searchText") ?: ""
                    aiAssistantBridge.searchInApp(appQuery, searchText, result)
                }
                "aiLookupContacts" -> {
                    val query = call.argument<String>("query") ?: ""
                    aiAssistantBridge.lookupContacts(query, result)
                }
                "aiPickAttachment" -> {
                    val kind = call.argument<String>("kind") ?: "image"
                    aiAssistantBridge.pickAttachment(kind, result)
                }
                "aiVoicePlayFile" -> {
                    val path = call.argument<String>("path") ?: ""
                    val speed = call.argument<Double>("speed") ?: 1.0
                    aiVoiceBridge.playAudioFile(path, speed, result)
                }
                "aiVoiceStopFile" -> {
                    aiVoiceBridge.stopAudioFile(interrupted = true)
                    result.success(true)
                }
                "aiVoicePlayChime" -> result.success(aiVoiceBridge.playActivationChime())
                "aiStartPcmCapture" -> aiVoiceBridge.startPcmCapture(result)
                "aiStopPcmCapture" -> {
                    aiVoiceBridge.stopPcmCapture()
                    result.success(true)
                }
                "aiStartFloatingOverlay" -> {
                    val config = call.argument<Map<String, Any?>>("config")
                    result.success(aiAssistantBridge.startFloatingOverlay(config))
                }
                "aiStopFloatingOverlay" -> result.success(aiAssistantBridge.stopFloatingOverlay())
                "aiSyncFloatingOverlay" -> {
                    val config = call.argument<Map<String, Any?>>("config")
                    result.success(aiAssistantBridge.syncOverlayConfig(config))
                }
                "aiConsumeLaunchIntent" -> {
                    val payload = pendingAssistantLaunch
                    pendingAssistantLaunch = null
                    result.success(payload)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = extractRiddhiLaunchPayload(intent)
        if (payload != null) {
            pendingAssistantLaunch = payload
            if (::aiVoiceBridge.isInitialized) {
                aiVoiceBridge.emitExternalEvent(
                    mapOf(
                        "type" to "assistantLaunch",
                        "section" to payload["section"],
                        "prompt" to payload["prompt"],
                        "automic" to payload["automic"],
                        "fromAssist" to payload["fromAssist"]
                    )
                )
            }
        }
    }

    private fun extractRiddhiLaunchPayload(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val uri = intent.data
        if (uri != null && uri.scheme == "kadakstore" && uri.host == "riddhi") {
            return mapOf(
                "section" to (uri.getQueryParameter("section") ?: "voice"),
                "prompt" to (uri.getQueryParameter("prompt") ?: ""),
                "automic" to (uri.getQueryParameter("automic") == "1"),
                "fromAssist" to true
            )
        }
        if (intent.action == Intent.ACTION_ASSIST) {
            return mapOf(
                "section" to "voice",
                "prompt" to "",
                "automic" to true,
                "fromAssist" to true
            )
        }
        return null
    }

    override fun onDestroy() {
        if (::shizukuBridge.isInitialized) shizukuBridge.detachListeners()
        if (::aiVoiceBridge.isInitialized) aiVoiceBridge.detach()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (::aiAssistantBridge.isInitialized && aiAssistantBridge.onRequestPermissionsResult(requestCode, grantResults)) {
            return
        }
        if (::cleanerBridge.isInitialized && cleanerBridge.onRequestPermissionsResult(requestCode)) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (::aiAssistantBridge.isInitialized && aiAssistantBridge.onActivityResult(requestCode, resultCode, data)) {
            return
        }
        if (::cleanerBridge.isInitialized && cleanerBridge.onActivityResult(requestCode, resultCode, data)) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
