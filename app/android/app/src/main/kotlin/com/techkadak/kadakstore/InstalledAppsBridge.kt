package com.techkadak.kadakstore

import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build

object InstalledAppsBridge {

    @Suppress("DEPRECATION")
    fun getInstalledPackages(context: Context, packageHints: List<String> = emptyList()): Map<String, Map<String, Any?>> {
        val pm = context.packageManager
        val result = mutableMapOf<String, Map<String, Any?>>()
        val candidatePackages = mutableSetOf<String>()
        candidatePackages.addAll(packageHints)

        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val activities = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(mainIntent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            pm.queryIntentActivities(mainIntent, 0)
        }
        activities.forEach { info ->
            info.activityInfo?.packageName?.let { candidatePackages.add(it) }
        }

        val certFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }

        for (pkg in candidatePackages) {
            try {
                val pInfo: PackageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(certFlags.toLong()))
                } else {
                    pm.getPackageInfo(pkg, certFlags)
                }
                val vCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    pInfo.longVersionCode
                } else {
                    pInfo.versionCode.toLong()
                }
                result[pkg] = mapOf(
                    "packageName" to pkg,
                    "versionName" to (pInfo.versionName ?: ""),
                    "versionCode" to vCode,
                    "signingCertSha256" to ApkInspector.extractSigningCertSha256(pInfo)
                )
            } catch (_: PackageManager.NameNotFoundException) {
            } catch (_: Exception) {
            }
        }
        return result
    }

    fun launchApp(context: Context, packageName: String): Boolean {
        val launchIntent = context.packageManager.getLaunchIntentForPackage(packageName) ?: return false
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(launchIntent)
        return true
    }
}
