package com.techkadak.kadakstore

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Phase 5 native bridge for Miku Browser:
 *  - Real Android runtime permissions for site camera / microphone /
 *    location requests. Granting the in-page prompt alone never gave the
 *    WebView access before, because the app itself had not asked Android.
 *  - Publishing finished downloads into the user's public
 *    Downloads/KadakStore folder via MediaStore (API 29+, no storage
 *    permission needed) or the legacy public Downloads directory
 *    (API 24-28, WRITE_EXTERNAL_STORAGE requested only then).
 *  - Opening / sharing / deleting those published files by content URI.
 */
class BrowserBridge(private val activity: Activity) {

    companion object {
        const val REQ_SITE_PERMISSIONS = 4501
        const val REQ_LEGACY_STORAGE = 4502
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingPermTypes: List<String> = emptyList()

    private data class PendingPublish(
        val path: String,
        val fileName: String,
        val mimeType: String?,
        val result: MethodChannel.Result
    )

    private var pendingPublish: PendingPublish? = null

    private fun androidPermissionsFor(type: String): List<String> = when (type) {
        "camera" -> listOf(Manifest.permission.CAMERA)
        "microphone" -> listOf(Manifest.permission.RECORD_AUDIO)
        "location" -> listOf(
            Manifest.permission.ACCESS_FINE_LOCATION,
            Manifest.permission.ACCESS_COARSE_LOCATION
        )
        else -> emptyList()
    }

    private fun isGranted(type: String): Boolean {
        val perms = androidPermissionsFor(type)
        if (perms.isEmpty()) return false
        // Location works with either fine or coarse; camera/mic need theirs.
        return perms.any {
            ContextCompat.checkSelfPermission(activity, it) ==
                PackageManager.PERMISSION_GRANTED
        }
    }

    fun checkSitePermissions(types: List<String>): Map<String, Boolean> =
        types.associateWith { isGranted(it) }

    fun requestSitePermissions(types: List<String>, result: MethodChannel.Result) {
        val missing = types
            .filter { !isGranted(it) }
            .flatMap { androidPermissionsFor(it) }
            .distinct()
        if (missing.isEmpty()) {
            result.success(checkSitePermissions(types))
            return
        }
        if (pendingPermResult != null) {
            // Another prompt is already on screen; report current state
            // instead of stacking system dialogs.
            result.success(checkSitePermissions(types))
            return
        }
        pendingPermResult = result
        pendingPermTypes = types
        ActivityCompat.requestPermissions(
            activity,
            missing.toTypedArray(),
            REQ_SITE_PERMISSIONS
        )
    }

    /** Returns true when the result belonged to this bridge. */
    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        when (requestCode) {
            REQ_SITE_PERMISSIONS -> {
                val res = pendingPermResult
                val types = pendingPermTypes
                pendingPermResult = null
                pendingPermTypes = emptyList()
                res?.success(checkSitePermissions(types))
                return true
            }
            REQ_LEGACY_STORAGE -> {
                val pending = pendingPublish
                pendingPublish = null
                if (pending != null) {
                    if (ContextCompat.checkSelfPermission(
                            activity,
                            Manifest.permission.WRITE_EXTERNAL_STORAGE
                        ) == PackageManager.PERMISSION_GRANTED
                    ) {
                        publishLegacy(pending)
                    } else {
                        pending.result.success(null)
                    }
                }
                return true
            }
        }
        return false
    }

    private fun mimeFor(fileName: String, mimeType: String?): String {
        if (!mimeType.isNullOrBlank() && mimeType != "application/octet-stream") {
            return mimeType
        }
        val ext = fileName.substringAfterLast('.', "").lowercase()
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext)
            ?: "application/octet-stream"
    }

    /**
     * Copies the staged file at [path] into Downloads/KadakStore.
     * Returns {uri, displayName} on success, null on failure (the Dart
     * side then keeps the staging file and labels it honestly).
     */
    fun publishDownload(
        path: String,
        fileName: String,
        mimeType: String?,
        result: MethodChannel.Result
    ) {
        val source = File(path)
        if (!source.exists()) {
            result.success(null)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            Thread {
                val published = try {
                    publishViaMediaStore(source, fileName, mimeType)
                } catch (_: Exception) {
                    null
                }
                mainHandler.post { result.success(published) }
            }.start()
            return
        }
        // API 24-28: public Downloads needs the legacy storage permission.
        if (ContextCompat.checkSelfPermission(
                activity,
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            publishLegacy(PendingPublish(path, fileName, mimeType, result))
        } else if (pendingPublish == null) {
            pendingPublish = PendingPublish(path, fileName, mimeType, result)
            ActivityCompat.requestPermissions(
                activity,
                arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                REQ_LEGACY_STORAGE
            )
        } else {
            result.success(null)
        }
    }

    private fun publishViaMediaStore(
        source: File,
        fileName: String,
        mimeType: String?
    ): Map<String, String>? {
        val resolver = activity.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
            put(MediaStore.Downloads.MIME_TYPE, mimeFor(fileName, mimeType))
            put(
                MediaStore.Downloads.RELATIVE_PATH,
                Environment.DIRECTORY_DOWNLOADS + "/KadakStore"
            )
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: return null
        try {
            val out = resolver.openOutputStream(uri) ?: throw IllegalStateException()
            out.use { output ->
                source.inputStream().use { input -> input.copyTo(output) }
            }
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (e: Exception) {
            // Never leave a half-written pending entry in Downloads.
            try {
                resolver.delete(uri, null, null)
            } catch (_: Exception) {
            }
            throw e
        }
        // MediaStore may have renamed on collision; report the real name.
        var displayName = fileName
        try {
            resolver.query(
                uri,
                arrayOf(MediaStore.Downloads.DISPLAY_NAME),
                null,
                null,
                null
            )?.use { c ->
                if (c.moveToFirst()) {
                    displayName = c.getString(0) ?: fileName
                }
            }
        } catch (_: Exception) {
        }
        return mapOf("uri" to uri.toString(), "displayName" to displayName)
    }

    private fun publishLegacy(pending: PendingPublish) {
        Thread {
            val published = try {
                @Suppress("DEPRECATION")
                val dir = File(
                    Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOWNLOADS
                    ),
                    "KadakStore"
                )
                if (!dir.exists()) dir.mkdirs()
                var target = File(dir, pending.fileName)
                var counter = 1
                while (target.exists()) {
                    val dot = pending.fileName.lastIndexOf('.')
                    val stem =
                        if (dot > 0) pending.fileName.substring(0, dot) else pending.fileName
                    val ext = if (dot > 0) pending.fileName.substring(dot) else ""
                    target = File(dir, "$stem (${counter++})$ext")
                }
                File(pending.path).inputStream().use { input ->
                    target.outputStream().use { output -> input.copyTo(output) }
                }
                val uri = FileProvider.getUriForFile(
                    activity,
                    activity.packageName + ".fileprovider",
                    target
                )
                mapOf("uri" to uri.toString(), "displayName" to target.name)
            } catch (_: Exception) {
                null
            }
            mainHandler.post { pending.result.success(published) }
        }.start()
    }

    fun openDownload(uriString: String, mimeType: String?): Boolean {
        return try {
            val uri = Uri.parse(uriString)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeFor(uri.lastPathSegment ?: "", mimeType))
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun shareDownload(uriString: String, mimeType: String?): Boolean {
        return try {
            val uri = Uri.parse(uriString)
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = mimeFor(uri.lastPathSegment ?: "", mimeType)
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(Intent.createChooser(intent, "Share karo"))
            true
        } catch (_: Exception) {
            false
        }
    }

    fun deleteDownload(uriString: String): Boolean {
        return try {
            activity.contentResolver.delete(Uri.parse(uriString), null, null) > 0
        } catch (_: Exception) {
            false
        }
    }
}
