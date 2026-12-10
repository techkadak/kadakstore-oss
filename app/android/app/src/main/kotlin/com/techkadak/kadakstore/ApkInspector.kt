package com.techkadak.kadakstore

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest

object ApkInspector {

    fun computeSha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(64 * 1024)
            var bytesRead: Int
            while (input.read(buffer).also { bytesRead = it } != -1) {
                digest.update(buffer, 0, bytesRead)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    @Suppress("DEPRECATION")
    fun extractSigningCertSha256(info: PackageInfo?): String? {
        if (info == null) return null
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = info.signingInfo ?: return null
            if (signingInfo.hasMultipleSigners()) signingInfo.apkContentsSigners
            else signingInfo.signingCertificateHistory
        } else {
            info.signatures
        }
        val first = signatures?.firstOrNull() ?: return null
        val digest = MessageDigest.getInstance("SHA-256").digest(first.toByteArray())
        return digest.joinToString("") { "%02x".format(it) }
    }

    @Suppress("DEPRECATION")
    fun inspectApk(context: Context, filePath: String, expectedSha256: String?): Map<String, Any?> {
        val file = File(filePath)
        if (!file.exists()) {
            return mapOf("exists" to false, "error" to "APK file not found")
        }

        val actualSha256 = computeSha256(file)
        val pm = context.packageManager
        val flags = PackageManager.GET_PERMISSIONS or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageManager.GET_SIGNING_CERTIFICATES
            } else {
                PackageManager.GET_SIGNATURES
            }

        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageArchiveInfo(filePath, PackageManager.PackageInfoFlags.of(flags.toLong()))
        } else {
            pm.getPackageArchiveInfo(filePath, flags)
        }

        pkgInfo?.applicationInfo?.apply {
            sourceDir = filePath
            publicSourceDir = filePath
        }

        val certSha256 = extractSigningCertSha256(pkgInfo)
        val versionCode = if (pkgInfo != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) pkgInfo.longVersionCode
            else pkgInfo.versionCode.toLong()
        } else 0L

        val installedConflict = pkgInfo?.packageName?.let { pkgName ->
            try {
                val installedInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getPackageInfo(
                        pkgName,
                        PackageManager.PackageInfoFlags.of(
                            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
                                PackageManager.GET_SIGNING_CERTIFICATES
                            else PackageManager.GET_SIGNATURES).toLong()
                        )
                    )
                } else {
                    pm.getPackageInfo(
                        pkgName,
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
                            PackageManager.GET_SIGNING_CERTIFICATES
                        else PackageManager.GET_SIGNATURES
                    )
                }
                val installedCert = extractSigningCertSha256(installedInfo)
                installedCert != null && certSha256 != null && !installedCert.equals(certSha256, ignoreCase = true)
            } catch (_: Exception) {
                false
            }
        } ?: false

        val normalizedExpected = expectedSha256?.trim()?.lowercase()?.takeIf { it.length == 64 }
        val checksumStatus = when {
            normalizedExpected == null -> "no_upstream_checksum"
            normalizedExpected == actualSha256.lowercase() -> "verified"
            else -> "mismatch"
        }

        return mapOf(
            "exists" to true,
            "sizeBytes" to file.length(),
            "actualSha256" to actualSha256,
            "expectedSha256" to normalizedExpected,
            "checksumStatus" to checksumStatus,
            "packageName" to pkgInfo?.packageName,
            "versionName" to pkgInfo?.versionName,
            "versionCode" to versionCode,
            "minSdk" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) pkgInfo?.applicationInfo?.minSdkVersion else null,
            "targetSdk" to pkgInfo?.applicationInfo?.targetSdkVersion,
            "permissions" to (pkgInfo?.requestedPermissions?.toList() ?: emptyList<String>()),
            "signingCertSha256" to certSha256,
            "signatureConflict" to installedConflict
        )
    }
}
