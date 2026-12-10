package com.techkadak.kadakstore

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.MethodChannel

object SelfUpdateBridge {

    @Suppress("DEPRECATION")
    fun getSelfInstallInfo(context: Context): Map<String, Any?> {
        val pm = context.packageManager
        val installer = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pm.getInstallSourceInfo(context.packageName).installingPackageName
            } else {
                pm.getInstallerPackageName(context.packageName)
            }
        } catch (_: Exception) {
            null
        }
        val certFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }
        val pInfo = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(context.packageName, PackageManager.PackageInfoFlags.of(certFlags.toLong()))
            } else {
                pm.getPackageInfo(context.packageName, certFlags)
            }
        } catch (_: Exception) {
            null
        }
        return mapOf(
            "packageName" to context.packageName,
            "installerPackageName" to installer,
            "isPlayStoreInstall" to (installer == "com.android.vending"),
            "signingCertSha256" to ApkInspector.extractSigningCertSha256(pInfo)
        )
    }

    fun checkPlayInAppUpdate(activity: Activity, result: MethodChannel.Result) {
        try {
            val manager = AppUpdateManagerFactory.create(activity)
            manager.appUpdateInfo
                .addOnSuccessListener { info ->
                    val available = info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE
                    val flexibleAllowed = info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE)
                    val immediateAllowed = info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE)
                    result.success(
                        mapOf(
                            "supported" to true,
                            "updateAvailable" to available,
                            "availableVersionCode" to info.availableVersionCode(),
                            "flexibleAllowed" to flexibleAllowed,
                            "immediateAllowed" to immediateAllowed
                        )
                    )
                }
                .addOnFailureListener { e ->
                    result.success(
                        mapOf(
                            "supported" to false,
                            "updateAvailable" to false,
                            "error" to (e.message ?: "Play update unavailable")
                        )
                    )
                }
        } catch (e: Exception) {
            result.success(mapOf("supported" to false, "updateAvailable" to false, "error" to e.message))
        }
    }

    fun startPlayInAppUpdate(activity: Activity, immediate: Boolean, result: MethodChannel.Result) {
        try {
            val manager = AppUpdateManagerFactory.create(activity)
            manager.appUpdateInfo
                .addOnSuccessListener { info ->
                    val type = if (immediate && info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE)) {
                        AppUpdateType.IMMEDIATE
                    } else {
                        AppUpdateType.FLEXIBLE
                    }
                    if (info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                        info.isUpdateTypeAllowed(type)
                    ) {
                        manager.startUpdateFlowForResult(
                            info,
                            activity,
                            AppUpdateOptions.newBuilder(type).build(),
                            9042
                        )
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                .addOnFailureListener {
                    result.success(false)
                }
        } catch (_: Exception) {
            result.success(false)
        }
    }
}
