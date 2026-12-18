package com.techkadak.kadakstore

import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.MediaPlayer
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
    private lateinit var streakAudioEngine: StreakAudioEngine

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        apkInstaller = ApkInstaller(applicationContext)
        cleanerBridge = CleanerBridge(this)
        shizukuBridge = ShizukuBridge(applicationContext).also { it.attachListeners() }
        streakAudioEngine = StreakAudioEngine(applicationContext)
        NotificationHelper.ensureChannels(applicationContext)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/install_events"
        ).setStreamHandler(apkInstaller)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/cleaner_events"
        ).setStreamHandler(cleanerBridge)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/platform"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDeviceSdk" -> result.success(Build.VERSION.SDK_INT)
                "playSoundFile" -> {
                    // K Morph intro sound: decoded from embedded base64 by
                    // Dart, played here with silent-mode respect.
                    val path = call.argument<String>("path") ?: ""
                    try {
                        val audioManager =
                            getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val silent = audioManager.ringerMode != AudioManager.RINGER_MODE_NORMAL
                        if (!silent && path.isNotEmpty()) {
                            val player = MediaPlayer()
                            player.setDataSource(path)
                            player.setOnPreparedListener { it.start() }
                            player.setOnCompletionListener { it.release() }
                            player.setOnErrorListener { mp, _, _ -> mp.release(); true }
                            player.prepareAsync()
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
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
                "shizukuStatus" -> result.success(shizukuBridge.getStatus())
                "shizukuRequestPermission" -> shizukuBridge.requestPermission(result)
                "shizukuOpenApp" -> result.success(shizukuBridge.openShizukuApp())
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

                // ---- Daily Streak & Learning Notifications ----
                "streakScheduleReminders" -> {
                    val dailyEnabled = call.argument<Boolean>("dailyEnabled") ?: true
                    val dailyHour = call.argument<Int>("dailyHour") ?: 19
                    val dailyMinute = call.argument<Int>("dailyMinute") ?: 30
                    val riskEnabled = call.argument<Boolean>("riskEnabled") ?: true
                    StreakReminderReceiver.scheduleDailyReminders(
                        applicationContext,
                        dailyEnabled,
                        dailyHour,
                        dailyMinute,
                        riskEnabled
                    )
                    result.success(true)
                }
                "streakShowInstantNotification" -> {
                    val id = call.argument<Int>("id") ?: 7703
                    val title = call.argument<String>("title") ?: "Tech Kadak Streak"
                    val body = call.argument<String>("body") ?: ""
                    NotificationHelper.showStreakNotification(applicationContext, id, title, body)
                    result.success(true)
                }

                // ---- Daily Streak Native Audio Engine (SoundPool + Media3 ExoPlayer) ----
                "audioPreload" -> {
                    val rawMap = call.argument<Map<String, String>>("assets") ?: emptyMap()
                    streakAudioEngine.preloadSounds(rawMap)
                    result.success(true)
                }
                "audioPlaySfx" -> {
                    val id = call.argument<String>("id") ?: ""
                    val volume = (call.argument<Double>("volume") ?: 0.85).toFloat()
                    val respectSilent = call.argument<Boolean>("respectSilentMode") ?: true
                    result.success(streakAudioEngine.playSfx(id, volume, respectSilent))
                }
                "audioStopAllSfx" -> {
                    streakAudioEngine.stopAllSfx()
                    result.success(true)
                }
                "audioPlayBgm" -> {
                    val assetPath = call.argument<String>("assetPath") ?: ""
                    val volume = (call.argument<Double>("volume") ?: 0.30).toFloat()
                    val respectSilent = call.argument<Boolean>("respectSilentMode") ?: true
                    streakAudioEngine.playBgm(assetPath, volume, respectSilent)
                    result.success(true)
                }
                "audioSetBgmVolume" -> {
                    val volume = (call.argument<Double>("volume") ?: 0.30).toFloat()
                    streakAudioEngine.setBgmVolume(volume)
                    result.success(true)
                }
                "audioStopBgm" -> {
                    streakAudioEngine.stopBgm()
                    result.success(true)
                }
                "audioVibrate" -> {
                    val durationMs = call.argument<Int>("durationMs") ?: 24
                    val respectSilent = call.argument<Boolean>("respectSilentMode") ?: true
                    streakAudioEngine.vibrate(durationMs, respectSilent)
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

                else -> result.notImplemented()
            }
        }
    }

    override fun onPause() {
        if (::streakAudioEngine.isInitialized) streakAudioEngine.onPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (::streakAudioEngine.isInitialized) streakAudioEngine.onResume()
    }

    override fun onDestroy() {
        if (::streakAudioEngine.isInitialized) streakAudioEngine.release()
        if (::shizukuBridge.isInitialized) shizukuBridge.detachListeners()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (::cleanerBridge.isInitialized && cleanerBridge.onRequestPermissionsResult(requestCode)) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (::cleanerBridge.isInitialized && cleanerBridge.onActivityResult(requestCode, resultCode, data)) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
