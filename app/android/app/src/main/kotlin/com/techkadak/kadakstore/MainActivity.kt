package com.techkadak.kadakstore

import android.os.Build
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private lateinit var apkInstaller: ApkInstaller

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        apkInstaller = ApkInstaller(applicationContext)
        NotificationHelper.ensureChannels(applicationContext)

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.techkadak.kadakstore/install_events"
        ).setStreamHandler(apkInstaller)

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
                else -> result.notImplemented()
            }
        }
    }
}
