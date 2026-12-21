package com.techkadak.kadakstore

import android.Manifest
import android.app.Activity
import android.app.DownloadManager
import android.app.RecoverableSecurityException
import android.app.usage.StorageStatsManager
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.os.storage.StorageManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.max

class CleanerBridge(private val activity: Activity) : EventChannel.StreamHandler {

    companion object {
        const val REQ_PERMISSIONS = 4401
        const val REQ_SAF_TREE = 4402
        const val REQ_MEDIA_DELETE = 4403
        const val REQ_Q_RECOVERABLE_DELETE = 4404
        const val REQ_MEDIA_TRASH = 4405

        private val JUNK_EXTENSIONS = setOf("tmp", "temp", "log", "bak", "old", "cache", "part", "dmp")
        private val APK_EXTENSIONS = setOf("apk", "apks", "xapk", "apkm")
        private val DOC_EXTENSIONS = setOf(
            "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx",
            "txt", "csv", "zip", "rar", "7z", "tar", "gz", "epub"
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private val cancelFlag = AtomicBoolean(false)

    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingSafResult: MethodChannel.Result? = null
    private var pendingDeleteResult: MethodChannel.Result? = null
    private var pendingTrashResult: MethodChannel.Result? = null
    private var pendingTrashTargets: List<DeleteTarget> = emptyList()

    private data class DeleteTarget(
        val id: String,
        val uriString: String,
        val path: String?,
        val source: String,
        val sizeBytes: Long,
        val isFolder: Boolean
    )

    private var pendingQTargets: ArrayList<DeleteTarget> = arrayListOf()
    private var pendingBatchTargets: List<DeleteTarget> = emptyList()
    private val deleteSucceededIds = arrayListOf<String>()
    private val deleteFailedIds = arrayListOf<String>()
    private var deleteFreedBytes: Long = 0L

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private fun emitEvent(map: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(map)
        }
    }

    fun cancelScan() {
        cancelFlag.set(true)
    }

    // -------------------------------------------------------------------------
    // Storage Overview & Category Stats (Real Device Data)
    // -------------------------------------------------------------------------

    fun getStorageOverview(result: MethodChannel.Result) {
        Thread {
            try {
                val overview = computeStorageOverview()
                mainHandler.post { result.success(overview) }
            } catch (e: Exception) {
                mainHandler.post { result.error("STORAGE_ERR", e.message, null) }
            }
        }.start()
    }

    private fun computeStorageOverview(): Map<String, Any?> {
        val ctx = activity.applicationContext
        var totalBytes = 0L
        var freeBytes = 0L

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val ssm = ctx.getSystemService(Context.STORAGE_STATS_SERVICE) as StorageStatsManager
                totalBytes = ssm.getTotalBytes(StorageManager.UUID_DEFAULT)
                freeBytes = ssm.getFreeBytes(StorageManager.UUID_DEFAULT)
            } catch (_: Exception) {}
        }
        if (totalBytes <= 0L) {
            val stat = StatFs(Environment.getDataDirectory().path)
            totalBytes = stat.totalBytes
            freeBytes = stat.availableBytes
        }
        val usedBytes = max(0L, totalBytes - freeBytes)

        val cr = ctx.contentResolver
        val (imgBytes, imgCount) = queryMediaSum(MediaStore.Images.Media.EXTERNAL_CONTENT_URI)
        val (vidBytes, vidCount) = queryMediaSum(MediaStore.Video.Media.EXTERNAL_CONTENT_URI)
        val (audBytes, audCount) = queryMediaSum(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI)

        var dlBytes = 0L
        var dlCount = 0
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val dl = queryMediaSum(MediaStore.Downloads.EXTERNAL_CONTENT_URI)
            dlBytes = dl.first
            dlCount = dl.second
        }

        val appTempBytes = computeDirBytes(ctx.cacheDir) +
            computeDirBytes(ctx.codeCacheDir) +
            (ctx.externalCacheDir?.let { computeDirBytes(it) } ?: 0L)

        var safCount = 0
        try {
            safCount = cr.persistedUriPermissions.count { it.isReadPermission }
        } catch (_: Exception) {}

        val knownMedia = imgBytes + vidBytes + audBytes + dlBytes
        val systemAndAppsBytes = max(0L, usedBytes - knownMedia)

        return mapOf(
            "totalBytes" to totalBytes,
            "usedBytes" to usedBytes,
            "freeBytes" to freeBytes,
            "imagesBytes" to imgBytes,
            "imagesCount" to imgCount,
            "videosBytes" to vidBytes,
            "videosCount" to vidCount,
            "audioBytes" to audBytes,
            "audioCount" to audCount,
            "downloadsBytes" to dlBytes,
            "downloadsCount" to dlCount,
            "appTempBytes" to appTempBytes,
            "systemAndOtherBytes" to systemAndAppsBytes,
            "safFolderCount" to safCount,
            "sdkInt" to Build.VERSION.SDK_INT
        )
    }

    private fun queryMediaSum(uri: Uri): Pair<Long, Int> {
        return try {
            var total = 0L
            var count = 0
            val proj = arrayOf(MediaStore.MediaColumns.SIZE)
            activity.contentResolver.query(uri, proj, null, null, null)?.use { c ->
                val sizeCol = c.getColumnIndex(MediaStore.MediaColumns.SIZE)
                if (sizeCol >= 0) {
                    while (c.moveToNext()) {
                        total += max(0L, c.getLong(sizeCol))
                        count++
                    }
                }
            }
            total to count
        } catch (_: Exception) {
            0L to 0
        }
    }

    private fun computeDirBytes(dir: File?): Long {
        if (dir == null || !dir.exists()) return 0L
        var sum = 0L
        dir.walkTopDown().forEach { f ->
            if (f.isFile) sum += max(0L, f.length())
        }
        return sum
    }

    // -------------------------------------------------------------------------
    // Permissions & SAF Folder Management (Android 13-16 Compliant)
    // -------------------------------------------------------------------------

    fun getPermissionStatus(): Map<String, Any?> {
        val ctx = activity.applicationContext
        val sdk = Build.VERSION.SDK_INT

        val imagesGranted: Boolean
        val videosGranted: Boolean
        val audioGranted: Boolean
        var visualPartial = false

        if (sdk >= Build.VERSION_CODES.TIRAMISU) {
            val imgFull = ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_MEDIA_IMAGES) == PackageManager.PERMISSION_GRANTED
            val vidFull = ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_MEDIA_VIDEO) == PackageManager.PERMISSION_GRANTED
            val partial = if (sdk >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) == PackageManager.PERMISSION_GRANTED
            } else {
                false
            }
            visualPartial = partial && (!imgFull || !vidFull)
            imagesGranted = imgFull || partial
            videosGranted = vidFull || partial
            audioGranted = ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_MEDIA_AUDIO) == PackageManager.PERMISSION_GRANTED
        } else {
            val legacy = ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
            imagesGranted = legacy
            videosGranted = legacy
            audioGranted = legacy
        }

        val safFolders = try {
            ctx.contentResolver.persistedUriPermissions.filter { it.isReadPermission }.map { perm ->
                mapOf(
                    "uri" to perm.uri.toString(),
                    "name" to extractSafDisplayName(perm.uri),
                    "canWrite" to perm.isWritePermission,
                    "persistedTime" to perm.persistedTime
                )
            }
        } catch (_: Exception) {
            emptyList<Map<String, Any?>>()
        }

        return mapOf(
            "sdkInt" to sdk,
            "imagesGranted" to imagesGranted,
            "videosGranted" to videosGranted,
            "audioGranted" to audioGranted,
            "visualPartial" to visualPartial,
            "safFolders" to safFolders,
            "androidLimitationNote" to "On Android 11–16, apps cannot clear another app's private /Android/data cache. KadakStore safely scans MediaStore libraries, Downloads/Documents in user-approved SAF folders, and safe internal temp staging."
        )
    }

    private fun extractSafDisplayName(uri: Uri): String {
        return try {
            val docId = DocumentsContract.getTreeDocumentId(uri)
            val idx = docId.indexOf(':')
            val raw = if (idx >= 0 && idx + 1 < docId.length) docId.substring(idx + 1) else docId
            if (raw.isBlank()) "Root Folder" else raw
        } catch (_: Exception) {
            uri.lastPathSegment ?: "Selected Folder"
        }
    }

    fun requestMediaPermissions(types: List<String>, result: MethodChannel.Result) {
        if (pendingPermResult != null) {
            result.error("BUSY", "Permission request already in progress", null)
            return
        }
        val toRequest = linkedSetOf<String>()
        val sdk = Build.VERSION.SDK_INT

        if (sdk >= Build.VERSION_CODES.TIRAMISU) {
            if (types.contains("images")) toRequest.add(Manifest.permission.READ_MEDIA_IMAGES)
            if (types.contains("videos")) toRequest.add(Manifest.permission.READ_MEDIA_VIDEO)
            if (types.contains("audio")) toRequest.add(Manifest.permission.READ_MEDIA_AUDIO)
            if (toRequest.isEmpty()) {
                toRequest.add(Manifest.permission.READ_MEDIA_IMAGES)
                toRequest.add(Manifest.permission.READ_MEDIA_VIDEO)
                toRequest.add(Manifest.permission.READ_MEDIA_AUDIO)
            }
        } else {
            toRequest.add(Manifest.permission.READ_EXTERNAL_STORAGE)
            if (sdk <= Build.VERSION_CODES.Q) {
                toRequest.add(Manifest.permission.WRITE_EXTERNAL_STORAGE)
            }
        }

        val needed = toRequest.filter {
            ContextCompat.checkSelfPermission(activity, it) != PackageManager.PERMISSION_GRANTED
        }
        if (needed.isEmpty()) {
            result.success(getPermissionStatus())
            return
        }

        pendingPermResult = result
        ActivityCompat.requestPermissions(activity, needed.toTypedArray(), REQ_PERMISSIONS)
    }

    fun pickSafFolder(result: MethodChannel.Result) {
        if (pendingSafResult != null) {
            result.error("BUSY", "Folder picker already open", null)
            return
        }
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                addFlags(
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                        Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
                )
            }
            pendingSafResult = result
            activity.startActivityForResult(intent, REQ_SAF_TREE)
        } catch (e: Exception) {
            pendingSafResult = null
            result.error("SAF_ERR", e.message, null)
        }
    }

    fun revokeSafFolder(uriString: String): Map<String, Any?> {
        try {
            val uri = Uri.parse(uriString)
            activity.contentResolver.releasePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
        } catch (_: Exception) {}
        return getPermissionStatus()
    }

    fun openAppStorageSettings() {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.fromParts("package", activity.packageName, null)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.startActivity(intent)
    }

    fun openSystemStorageScreen(): Boolean {
        return try {
            activity.startActivity(Intent(Settings.ACTION_INTERNAL_STORAGE_SETTINGS))
            true
        } catch (_: Exception) {
            false
        }
    }

    fun openSystemDownloads(): Boolean {
        return try {
            activity.startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS))
            true
        } catch (_: Exception) {
            false
        }
    }

    fun openFileInSystem(uriOrPath: String, mimeType: String?): Boolean {
        return try {
            val uri = if (uriOrPath.startsWith("content://")) {
                Uri.parse(uriOrPath)
            } else {
                val f = File(uriOrPath.removePrefix("file://"))
                FileProvider.getUriForFile(activity, "${activity.packageName}.fileprovider", f)
            }
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeType ?: "*/*")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    // -------------------------------------------------------------------------
    // Activity / Permission Callbacks
    // -------------------------------------------------------------------------

    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQ_PERMISSIONS) return false
        val res = pendingPermResult
        pendingPermResult = null
        res?.success(getPermissionStatus())
        return true
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        when (requestCode) {
            REQ_SAF_TREE -> {
                val res = pendingSafResult
                pendingSafResult = null
                if (resultCode == Activity.RESULT_OK && data?.data != null) {
                    val treeUri = data.data!!
                    val flags = data.flags and (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                    val persistFlags = if (flags == 0) {
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    } else {
                        flags
                    }
                    try {
                        activity.contentResolver.takePersistableUriPermission(treeUri, persistFlags)
                    } catch (_: Exception) {
                        try {
                            activity.contentResolver.takePersistableUriPermission(
                                treeUri,
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                            )
                        } catch (_: Exception) {}
                    }
                }
                res?.success(getPermissionStatus())
                return true
            }

            REQ_MEDIA_DELETE -> {
                val res = pendingDeleteResult
                pendingDeleteResult = null
                val cr = activity.contentResolver
                if (resultCode == Activity.RESULT_OK) {
                    for (t in pendingBatchTargets) {
                        val stillExists = checkUriExists(cr, Uri.parse(t.uriString))
                        if (!stillExists) {
                            deleteSucceededIds.add(t.id)
                            deleteFreedBytes += max(0L, t.sizeBytes)
                        } else {
                            deleteFailedIds.add(t.id)
                        }
                    }
                } else {
                    for (t in pendingBatchTargets) {
                        deleteFailedIds.add(t.id)
                    }
                }
                pendingBatchTargets = emptyList()
                res?.success(
                    mapOf(
                        "deletedIds" to deleteSucceededIds.toList(),
                        "failedIds" to deleteFailedIds.toList(),
                        "freedBytes" to deleteFreedBytes,
                        "cancelled" to (resultCode != Activity.RESULT_OK)
                    )
                )
                return true
            }

            REQ_MEDIA_TRASH -> {
                val res = pendingTrashResult
                pendingTrashResult = null
                val trashed = arrayListOf<String>()
                val failed = arrayListOf<String>()
                if (resultCode == Activity.RESULT_OK) {
                    for (t in pendingTrashTargets) {
                        if (isUriTrashed(Uri.parse(t.uriString))) {
                            trashed.add(t.id)
                        } else {
                            failed.add(t.id)
                        }
                    }
                } else {
                    failed.addAll(pendingTrashTargets.map { it.id })
                }
                pendingTrashTargets = emptyList()
                failed.addAll(pendingTrashUnsupportedIds)
                pendingTrashUnsupportedIds = emptyList()
                res?.success(
                    mapOf(
                        "trashedIds" to trashed,
                        "failedIds" to failed,
                        "cancelled" to (resultCode != Activity.RESULT_OK)
                    )
                )
                return true
            }

            REQ_Q_RECOVERABLE_DELETE -> {
                if (resultCode == Activity.RESULT_OK && pendingQTargets.isNotEmpty()) {
                    val done = pendingQTargets.removeAt(0)
                    deleteSucceededIds.add(done.id)
                    deleteFreedBytes += max(0L, done.sizeBytes)
                } else if (pendingQTargets.isNotEmpty()) {
                    val skipped = pendingQTargets.removeAt(0)
                    deleteFailedIds.add(skipped.id)
                }
                processNextQDelete()
                return true
            }
        }
        return false
    }

    private fun checkUriExists(cr: ContentResolver, uri: Uri): Boolean {
        return try {
            cr.query(uri, arrayOf(MediaStore.MediaColumns._ID), null, null, null)?.use { c ->
                c.moveToFirst()
            } ?: false
        } catch (_: Exception) {
            false
        }
    }

    // -------------------------------------------------------------------------
    // Real Media Thumbnail Loader
    // -------------------------------------------------------------------------

    fun getMediaThumbnail(uriString: String, maxPx: Int, result: MethodChannel.Result) {
        Thread {
            val bytes = try {
                val uri = Uri.parse(uriString)
                val bmp: Bitmap? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && uriString.startsWith("content://")) {
                    try {
                        activity.contentResolver.loadThumbnail(uri, Size(maxPx, maxPx), null)
                    } catch (_: Exception) {
                        decodeStreamThumbnail(uri, maxPx)
                    }
                } else {
                    decodeStreamThumbnail(uri, maxPx)
                }
                if (bmp != null) {
                    val out = ByteArrayOutputStream()
                    bmp.compress(Bitmap.CompressFormat.JPEG, 76, out)
                    bmp.recycle()
                    out.toByteArray()
                } else {
                    null
                }
            } catch (_: Exception) {
                null
            }
            mainHandler.post { result.success(bytes) }
        }.start()
    }

    private fun decodeStreamThumbnail(uri: Uri, maxPx: Int): Bitmap? {
        val cr = activity.contentResolver
        val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        val openBounds: () -> InputStream? = {
            if (uri.scheme == "file" || uri.scheme == null) {
                File(uri.path ?: uri.toString()).takeIf { it.exists() }?.inputStream()
            } else {
                cr.openInputStream(uri)
            }
        }
        openBounds()?.use { BitmapFactory.decodeStream(it, null, opts) }
        if (opts.outWidth <= 0 || opts.outHeight <= 0) return null

        var sample = 1
        while (opts.outWidth / sample > maxPx * 2 || opts.outHeight / sample > maxPx * 2) {
            sample *= 2
        }
        val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sample }
        return openBounds()?.use { BitmapFactory.decodeStream(it, null, decodeOpts) }
    }

    // -------------------------------------------------------------------------
    // Real Comprehensive Device Scan (8 Sequential Categories)
    // -------------------------------------------------------------------------

    private data class ScannedRecord(
        val id: String,
        val uriString: String,
        val path: String?,
        val name: String,
        val sizeBytes: Long,
        val modifiedMillis: Long,
        val category: String, // image | video | audio | document | download | apk | junk | folder
        val bucketName: String,
        val mimeType: String,
        val source: String, // media | saf | app_file
        val width: Int = 0,
        val height: Int = 0,
        var sha256: String? = null,
        var dHash: Long? = null,
        var blurScore: Double? = null
    ) {
        fun toMap(extraTag: String? = null): Map<String, Any?> = mapOf(
            "id" to id,
            "uri" to uriString,
            "path" to path,
            "name" to name,
            "sizeBytes" to sizeBytes,
            "modifiedMillis" to modifiedMillis,
            "category" to category,
            "bucketName" to bucketName,
            "mimeType" to mimeType,
            "source" to source,
            "width" to width,
            "height" to height,
            "hash" to sha256,
            "blurScore" to blurScore,
            "tag" to extraTag
        )
    }

    fun startFullScan(result: MethodChannel.Result) {
        cancelFlag.set(false)
        Thread {
            try {
                val payload = performRealScan()
                mainHandler.post { result.success(payload) }
            } catch (e: Exception) {
                mainHandler.post { result.error("SCAN_ERR", e.message, null) }
            }
        }.start()
    }

    private fun performRealScan(): Map<String, Any?> {
        val perms = getPermissionStatus()
        val nowSec = System.currentTimeMillis()
        val thirtyDaysAgo = nowSec - (30L * 24L * 3600L * 1000L)
        val sixMonthsAgo = nowSec - (180L * 24L * 3600L * 1000L)
        val twoHoursAgo = nowSec - (2L * 3600L * 1000L)

        val ctx = activity.applicationContext
        val cr = ctx.contentResolver

        val junkItems = arrayListOf<Map<String, Any?>>()
        val emptyFolders = arrayListOf<Map<String, Any?>>()
        val allImages = arrayListOf<ScannedRecord>()
        val allVideos = arrayListOf<ScannedRecord>()
        val allAudio = arrayListOf<ScannedRecord>()
        val allDocuments = arrayListOf<ScannedRecord>()
        val allDownloads = arrayListOf<ScannedRecord>()
        val allApks = arrayListOf<Map<String, Any?>>()
        val screenshots = arrayListOf<Map<String, Any?>>()
        val unusedMedia = arrayListOf<Map<String, Any?>>()
        val folderUsage = hashMapOf<String, Long>()

        var totalScannedFiles = 0
        var lastTickTime = 0L

        fun reportProgress(
            stepIndex: Int,
            categoryKey: String,
            label: String,
            fraction: Double,
            currentPath: String
        ) {
            val t = System.currentTimeMillis()
            if (t - lastTickTime < 75 && fraction < 1.0 && fraction > 0.0) return
            lastTickTime = t
            val overall = ((stepIndex + fraction.coerceIn(0.0, 1.0)) / 8.0).coerceIn(0.0, 1.0)
            emitEvent(
                mapOf(
                    "type" to "progress",
                    "stepIndex" to stepIndex,
                    "totalSteps" to 8,
                    "categoryKey" to categoryKey,
                    "label" to label,
                    "progress" to overall,
                    "scannedCount" to totalScannedFiles,
                    "currentPath" to currentPath
                )
            )
        }

        fun trackFolder(bucket: String, bytes: Long) {
            if (bucket.isBlank()) return
            folderUsage[bucket] = (folderUsage[bucket] ?: 0L) + max(0L, bytes)
        }

        // STEP 0: Junk files (safe app staging + temp/cache + SAF junk + empty folders)
        reportProgress(0, "junk", "Scanning temp caches & junk", 0.1, ctx.cacheDir.path)
        listOfNotNull(ctx.cacheDir, ctx.codeCacheDir, ctx.externalCacheDir).forEach { dir ->
            dir.walkTopDown().forEach { f ->
                if (cancelFlag.get()) return@forEach
                if (f.isFile && f.length() > 0L) {
                    val ext = f.extension.lowercase()
                    val isPartOld = ext == "part" && f.lastModified() < twoHoursAgo
                    if (ext in JUNK_EXTENSIONS || isPartOld || f.parentFile == ctx.externalCacheDir) {
                        totalScannedFiles++
                        junkItems.add(
                            mapOf(
                                "id" to "appfile:${f.absolutePath}",
                                "uri" to Uri.fromFile(f).toString(),
                                "path" to f.absolutePath,
                                "name" to f.name,
                                "sizeBytes" to f.length(),
                                "modifiedMillis" to f.lastModified(),
                                "category" to "junk",
                                "bucketName" to "App Temp Cache",
                                "mimeType" to "application/octet-stream",
                                "source" to "app_file",
                                "tag" to if (isPartOld) "Leftover Partial Download" else "App Temp File"
                            )
                        )
                    }
                }
            }
        }

        // Walk SAF Folders if any authorized
        val persistedTrees = try {
            cr.persistedUriPermissions.filter { it.isReadPermission }.map { it.uri }
        } catch (_: Exception) {
            emptyList()
        }
        if (persistedTrees.isNotEmpty() && !cancelFlag.get()) {
            scanSafTrees(
                cr = cr,
                treeUris = persistedTrees,
                onFile = { rec ->
                    totalScannedFiles++
                    trackFolder(rec.bucketName, rec.sizeBytes)
                    val ext = rec.name.substringAfterLast('.', "").lowercase()
                    when {
                        ext in JUNK_EXTENSIONS || rec.name.startsWith("._") -> {
                            junkItems.add(rec.toMap("Temp / Residual File"))
                        }
                        ext in APK_EXTENSIONS -> {
                            // APKs are user files: APK Finder only, never
                            // junk (junk gets pre-selected for cleanup).
                            allApks.add(rec.toMap("APK Installer"))
                        }
                        ext in DOC_EXTENSIONS -> allDocuments.add(rec)
                        rec.bucketName.contains("download", ignoreCase = true) -> allDownloads.add(rec)
                    }
                    reportProgress(0, "junk", "Scanning authorized folders", 0.75, rec.name)
                },
                onEmptyFolder = { folderRec ->
                    // Only in emptyFolders; the junk screen merges both
                    // lists, so adding it to junk too listed it twice.
                    emptyFolders.add(folderRec.toMap("Empty Directory"))
                }
            )
        }

        if (cancelFlag.get()) return mapOf("cancelled" to true)
        reportProgress(0, "junk", "Junk sweep complete", 1.0, "${junkItems.size} items")

        // Query MediaStore Images once cleanly if permitted
        if (perms["imagesGranted"] == true && !cancelFlag.get()) {
            reportProgress(1, "duplicate_photos", "Reading photo library", 0.05, "MediaStore.Images")
            queryImages(cr, allImages, screenshots, unusedMedia, sixMonthsAgo) { name, frac ->
                totalScannedFiles++
                reportProgress(1, "duplicate_photos", "Scanning photos for exact & visual duplicates", frac * 0.5, name)
            }
            allImages.forEach { trackFolder(it.bucketName, it.sizeBytes) }
        }

        // STEP 1 & STEP 2: Exact Duplicate Photos + Visually Similar & Blurry Photos
        val exactDuplicatePhotoGroups = arrayListOf<Map<String, Any?>>()
        val similarPhotoGroups = arrayListOf<Map<String, Any?>>()
        val blurryPhotos = arrayListOf<Map<String, Any?>>()

        if (allImages.isNotEmpty() && !cancelFlag.get()) {
            val sameSizeImgBuckets = allImages.filter { it.sizeBytes > 0 }.groupBy { it.sizeBytes }.values.filter { it.size >= 2 }
            val hashedImgGroups = hashAndGroupRecords(cr, sameSizeImgBuckets) { idx, total ->
                reportProgress(1, "duplicate_photos", "Comparing exact photo SHA-256 hashes", 0.5 + 0.5 * (idx.toDouble() / max(1, total)), "Hashing candidate photos")
            }
            exactDuplicatePhotoGroups.addAll(hashedImgGroups)
        }

        if (cancelFlag.get()) return mapOf("cancelled" to true)

        if (allImages.isNotEmpty()) {
            // Compute dHash + Laplacian blur on top 280 recent images safely without OOM
            val sampleForVisual = allImages.sortedByDescending { it.modifiedMillis }.take(280)
            for ((i, rec) in sampleForVisual.withIndex()) {
                if (cancelFlag.get()) break
                computeVisualSignature(cr, rec)
                if ((rec.blurScore ?: 999.0) < 22.0 && rec.width >= 320 && rec.height >= 320) {
                    blurryPhotos.add(rec.toMap("Low sharpness (${String.format("%.1f", rec.blurScore)})"))
                }
                reportProgress(2, "similar_photos", "Analyzing visual similarity & focus blur", (i + 1).toDouble() / max(1, sampleForVisual.size), rec.name)
            }
            if (!cancelFlag.get()) {
                similarPhotoGroups.addAll(clusterSimilarPhotos(sampleForVisual, exactDuplicatePhotoGroups))
            }
        }
        if (cancelFlag.get()) return mapOf("cancelled" to true)

        // STEP 3: Videos (Large + Duplicates)
        val duplicateVideoGroups = arrayListOf<Map<String, Any?>>()
        if (perms["videosGranted"] == true) {
            reportProgress(3, "videos", "Scanning videos", 0.1, "MediaStore.Video")
            queryGenericMedia(cr, MediaStore.Video.Media.EXTERNAL_CONTENT_URI, "video", allVideos) { name, frac ->
                totalScannedFiles++
                reportProgress(3, "videos", "Indexing video files & sizes", frac, name)
            }
            allVideos.forEach { trackFolder(it.bucketName, it.sizeBytes) }
            val sameSizeVid = allVideos.filter { it.sizeBytes > 0 }.groupBy { it.sizeBytes }.values.filter { it.size >= 2 }
            duplicateVideoGroups.addAll(hashAndGroupRecords(cr, sameSizeVid) { _, _ -> })
        }
        if (cancelFlag.get()) return mapOf("cancelled" to true)
        reportProgress(3, "videos", "Video scan complete", 1.0, "${allVideos.size} videos")

        // Audio Duplicates (checked silently alongside downloads)
        val duplicateAudioGroups = arrayListOf<Map<String, Any?>>()
        if (perms["audioGranted"] == true) {
            queryGenericMedia(cr, MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, "audio", allAudio) { _, _ ->
                totalScannedFiles++
            }
            allAudio.forEach { trackFolder(it.bucketName, it.sizeBytes) }
            val sameSizeAud = allAudio.filter { it.sizeBytes > 0 }.groupBy { it.sizeBytes }.values.filter { it.size >= 2 }
            duplicateAudioGroups.addAll(hashAndGroupRecords(cr, sameSizeAud) { _, _ -> })
        }

        // STEP 4: Old Downloads + MediaStore.Downloads (on Android 10+)
        reportProgress(4, "old_downloads", "Checking downloads folder", 0.2, "Downloads")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            queryDownloadsMedia(cr, allDownloads, allDocuments, allApks, junkItems) { name, frac ->
                totalScannedFiles++
                reportProgress(4, "old_downloads", "Inspecting accessible downloads", frac, name)
            }
            allDownloads.forEach { trackFolder(it.bucketName, it.sizeBytes) }
        }
        val oldDownloads = allDownloads
            .filter { it.modifiedMillis > 0 && it.modifiedMillis < thirtyDaysAgo }
            .sortedByDescending { it.sizeBytes }
            .map { it.toMap("Downloaded >30d ago") }
        reportProgress(4, "old_downloads", "Downloads inspected", 1.0, "${oldDownloads.size} old files")

        // STEP 5: Large Files Summary
        reportProgress(5, "large_files", "Ranking heavy & large files", 0.35, "Analyzing sizes")
        val largeFiles = arrayListOf<Map<String, Any?>>()
        allVideos.filter { it.sizeBytes >= 20L * 1024L * 1024L }.forEach { largeFiles.add(it.toMap("Large Video")) }
        allImages.filter { it.sizeBytes >= 3L * 1024L * 1024L }.forEach { largeFiles.add(it.toMap("High-Res Image")) }
        allDocuments.filter { it.sizeBytes >= 5L * 1024L * 1024L }.forEach { largeFiles.add(it.toMap("Large Document")) }
        allDownloads.filter { it.sizeBytes >= 10L * 1024L * 1024L }.forEach { rec ->
            if (largeFiles.none { it["id"] == rec.id }) {
                largeFiles.add(rec.toMap("Large Download"))
            }
        }
        val sortedLargeFiles = largeFiles.sortedByDescending { (it["sizeBytes"] as? Number)?.toLong() ?: 0L }
        reportProgress(5, "large_files", "Large files ranked", 1.0, "${sortedLargeFiles.size} heavy items")

        // STEP 6: Documents + Duplicate Docs
        reportProgress(6, "documents", "Analyzing documents & duplicates", 0.5, "Documents")
        val sameSizeDocs = (allDocuments + allDownloads).distinctBy { it.id }
            .filter { it.sizeBytes > 0 }
            .groupBy { it.sizeBytes }
            .values.filter { it.size >= 2 }
        val duplicateDocGroups = hashAndGroupRecords(cr, sameSizeDocs) { _, _ -> }
        reportProgress(6, "documents", "Document analysis complete", 1.0, "${allDocuments.size} docs")

        // STEP 7: APK Files + Storage Breakdown
        reportProgress(7, "apk_files", "Indexing APKs & storage folders", 0.5, "APKs & Folders")

        val topFolders = folderUsage.entries
            .sortedByDescending { it.value }
            .take(12)
            .map { mapOf("name" to it.key, "sizeBytes" to it.value) }

        val storageOverview = computeStorageOverview()

        reportProgress(7, "apk_files", "Scan completed", 1.0, "Ready")

        // Exact photo duplicates live in exactDuplicatePhotoGroups only.
        // Including them here too double-counted every photo group in
        // the Duplicate Files module and the recommended-cleanup total.
        val allDuplicateFileGroups = arrayListOf<Map<String, Any?>>()
        allDuplicateFileGroups.addAll(duplicateVideoGroups)
        allDuplicateFileGroups.addAll(duplicateAudioGroups)
        allDuplicateFileGroups.addAll(duplicateDocGroups)

        return mapOf(
            "cancelled" to false,
            "scannedAtMillis" to System.currentTimeMillis(),
            "scannedTotalFiles" to totalScannedFiles,
            "storageOverview" to storageOverview,
            "junkItems" to junkItems,
            "emptyFolders" to emptyFolders,
            "exactDuplicatePhotoGroups" to exactDuplicatePhotoGroups,
            "similarPhotoGroups" to similarPhotoGroups,
            "blurryPhotos" to blurryPhotos,
            "duplicateFileGroups" to allDuplicateFileGroups,
            "largeFiles" to sortedLargeFiles,
            "oldDownloads" to oldDownloads,
            "screenshots" to screenshots,
            "unusedMedia" to unusedMedia,
            "apkFiles" to allApks,
            "topFolders" to topFolders,
            "permissions" to perms
        )
    }

    private fun queryImages(
        cr: ContentResolver,
        outAll: MutableList<ScannedRecord>,
        outScreenshots: MutableList<Map<String, Any?>>,
        outUnused: MutableList<Map<String, Any?>>,
        sixMonthsAgoMillis: Long,
        onRow: (String, Double) -> Unit
    ) {
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val relCol = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.MediaColumns.RELATIVE_PATH
        } else {
            @Suppress("DEPRECATION")
            MediaStore.MediaColumns.DATA
        }
        val proj = arrayOf(
            MediaStore.Images.Media._ID,
            MediaStore.Images.Media.DISPLAY_NAME,
            MediaStore.Images.Media.SIZE,
            MediaStore.Images.Media.DATE_MODIFIED,
            MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
            MediaStore.Images.Media.MIME_TYPE,
            MediaStore.Images.Media.WIDTH,
            MediaStore.Images.Media.HEIGHT,
            relCol
        )
        cr.query(uri, proj, null, null, "${MediaStore.Images.Media.DATE_MODIFIED} DESC")?.use { c ->
            val total = max(1, c.count)
            val idIdx = c.getColumnIndexOrThrow(MediaStore.Images.Media._ID)
            val nameIdx = c.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
            val sizeIdx = c.getColumnIndex(MediaStore.Images.Media.SIZE)
            val modIdx = c.getColumnIndex(MediaStore.Images.Media.DATE_MODIFIED)
            val bktIdx = c.getColumnIndex(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
            val mimeIdx = c.getColumnIndex(MediaStore.Images.Media.MIME_TYPE)
            val wIdx = c.getColumnIndex(MediaStore.Images.Media.WIDTH)
            val hIdx = c.getColumnIndex(MediaStore.Images.Media.HEIGHT)
            val pathIdx = c.getColumnIndex(relCol)

            var pos = 0
            while (c.moveToNext()) {
                if (cancelFlag.get()) break
                pos++
                val id = c.getLong(idIdx)
                val contentUri = ContentUris.withAppendedId(uri, id)
                val name = if (nameIdx >= 0) c.getString(nameIdx) ?: "IMG_$id.jpg" else "IMG_$id.jpg"
                val size = if (sizeIdx >= 0) max(0L, c.getLong(sizeIdx)) else 0L
                val modMs = if (modIdx >= 0) c.getLong(modIdx) * 1000L else 0L
                val bucket = if (bktIdx >= 0) c.getString(bktIdx) ?: "Photos" else "Photos"
                val mime = if (mimeIdx >= 0) c.getString(mimeIdx) ?: "image/jpeg" else "image/jpeg"
                val w = if (wIdx >= 0) c.getInt(wIdx) else 0
                val h = if (hIdx >= 0) c.getInt(hIdx) else 0
                val rel = if (pathIdx >= 0) c.getString(pathIdx) else null

                if (size <= 0L) continue
                val rec = ScannedRecord(
                    id = "media_img:$id",
                    uriString = contentUri.toString(),
                    path = rel,
                    name = name,
                    sizeBytes = size,
                    modifiedMillis = modMs,
                    category = "image",
                    bucketName = bucket,
                    mimeType = mime,
                    source = "media",
                    width = w,
                    height = h
                )
                outAll.add(rec)
                if (bucket.contains("screenshot", ignoreCase = true) ||
                    (rel?.contains("screenshot", ignoreCase = true) == true) ||
                    name.startsWith("Screenshot", ignoreCase = true)
                ) {
                    outScreenshots.add(rec.toMap("Screenshot"))
                }
                if (modMs in 1 until sixMonthsAgoMillis && size >= 512L * 1024L) {
                    outUnused.add(rec.toMap("Untouched >6 months"))
                }
                onRow(name, pos.toDouble() / total)
            }
        }
    }

    private fun queryGenericMedia(
        cr: ContentResolver,
        uri: Uri,
        category: String,
        outList: MutableList<ScannedRecord>,
        onRow: (String, Double) -> Unit
    ) {
        val relCol = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.MediaColumns.RELATIVE_PATH
        } else {
            @Suppress("DEPRECATION")
            MediaStore.MediaColumns.DATA
        }
        val proj = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_MODIFIED,
            MediaStore.MediaColumns.BUCKET_DISPLAY_NAME,
            MediaStore.MediaColumns.MIME_TYPE,
            relCol
        )
        cr.query(uri, proj, null, null, "${MediaStore.MediaColumns.SIZE} DESC")?.use { c ->
            val total = max(1, c.count)
            val idIdx = c.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
            val nameIdx = c.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
            val sizeIdx = c.getColumnIndex(MediaStore.MediaColumns.SIZE)
            val modIdx = c.getColumnIndex(MediaStore.MediaColumns.DATE_MODIFIED)
            val bktIdx = c.getColumnIndex(MediaStore.MediaColumns.BUCKET_DISPLAY_NAME)
            val mimeIdx = c.getColumnIndex(MediaStore.MediaColumns.MIME_TYPE)
            val pathIdx = c.getColumnIndex(relCol)

            var pos = 0
            while (c.moveToNext()) {
                if (cancelFlag.get()) break
                pos++
                val id = c.getLong(idIdx)
                val contentUri = ContentUris.withAppendedId(uri, id)
                val name = if (nameIdx >= 0) c.getString(nameIdx) ?: "$category-$id" else "$category-$id"
                val size = if (sizeIdx >= 0) max(0L, c.getLong(sizeIdx)) else 0L
                val modMs = if (modIdx >= 0) c.getLong(modIdx) * 1000L else 0L
                val bucket = if (bktIdx >= 0) c.getString(bktIdx) ?: category else category
                val mime = if (mimeIdx >= 0) c.getString(mimeIdx) ?: "*/*" else "*/*"
                val rel = if (pathIdx >= 0) c.getString(pathIdx) else null
                if (size <= 0L) continue
                outList.add(
                    ScannedRecord(
                        id = "media_$category:$id",
                        uriString = contentUri.toString(),
                        path = rel,
                        name = name,
                        sizeBytes = size,
                        modifiedMillis = modMs,
                        category = category,
                        bucketName = bucket,
                        mimeType = mime,
                        source = "media"
                    )
                )
                onRow(name, pos.toDouble() / total)
            }
        }
    }

    private fun queryDownloadsMedia(
        cr: ContentResolver,
        outDownloads: MutableList<ScannedRecord>,
        outDocs: MutableList<ScannedRecord>,
        outApks: MutableList<Map<String, Any?>>,
        outJunk: MutableList<Map<String, Any?>>,
        onRow: (String, Double) -> Unit
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val uri = MediaStore.Downloads.EXTERNAL_CONTENT_URI
        val proj = arrayOf(
            MediaStore.Downloads._ID,
            MediaStore.Downloads.DISPLAY_NAME,
            MediaStore.Downloads.SIZE,
            MediaStore.Downloads.DATE_MODIFIED,
            MediaStore.Downloads.MIME_TYPE,
            MediaStore.Downloads.RELATIVE_PATH
        )
        try {
            cr.query(uri, proj, null, null, "${MediaStore.Downloads.DATE_MODIFIED} DESC")?.use { c ->
                val total = max(1, c.count)
                val idIdx = c.getColumnIndexOrThrow(MediaStore.Downloads._ID)
                val nameIdx = c.getColumnIndex(MediaStore.Downloads.DISPLAY_NAME)
                val sizeIdx = c.getColumnIndex(MediaStore.Downloads.SIZE)
                val modIdx = c.getColumnIndex(MediaStore.Downloads.DATE_MODIFIED)
                val mimeIdx = c.getColumnIndex(MediaStore.Downloads.MIME_TYPE)
                val pathIdx = c.getColumnIndex(MediaStore.Downloads.RELATIVE_PATH)

                var pos = 0
                while (c.moveToNext()) {
                    if (cancelFlag.get()) break
                    pos++
                    val id = c.getLong(idIdx)
                    val contentUri = ContentUris.withAppendedId(uri, id)
                    val name = if (nameIdx >= 0) c.getString(nameIdx) ?: "download_$id" else "download_$id"
                    val size = if (sizeIdx >= 0) max(0L, c.getLong(sizeIdx)) else 0L
                    val modMs = if (modIdx >= 0) c.getLong(modIdx) * 1000L else 0L
                    val mime = if (mimeIdx >= 0) c.getString(mimeIdx) ?: "application/octet-stream" else "application/octet-stream"
                    val rel = if (pathIdx >= 0) c.getString(pathIdx) else "Download/"
                    if (size <= 0L) continue

                    val ext = name.substringAfterLast('.', "").lowercase()
                    val cat = when {
                        ext in APK_EXTENSIONS -> "apk"
                        ext in DOC_EXTENSIONS -> "document"
                        else -> "download"
                    }
                    val rec = ScannedRecord(
                        id = "media_dl:$id",
                        uriString = contentUri.toString(),
                        path = rel,
                        name = name,
                        sizeBytes = size,
                        modifiedMillis = modMs,
                        category = cat,
                        bucketName = "Downloads",
                        mimeType = mime,
                        source = "media"
                    )
                    outDownloads.add(rec)
                    if (cat == "document") outDocs.add(rec)
                    if (cat == "apk") {
                        outApks.add(rec.toMap("Downloaded APK"))
                    }
                    if (ext in JUNK_EXTENSIONS) {
                        outJunk.add(rec.toMap("Temp Download"))
                    }
                    onRow(name, pos.toDouble() / total)
                }
            }
        } catch (_: Exception) {}
    }

    private fun scanSafTrees(
        cr: ContentResolver,
        treeUris: List<Uri>,
        onFile: (ScannedRecord) -> Unit,
        onEmptyFolder: (ScannedRecord) -> Unit
    ): Int {
        var count = 0
        for (treeUri in treeUris) {
            if (cancelFlag.get()) break
            val rootId = DocumentsContract.getTreeDocumentId(treeUri)
            val stack = ArrayDeque<Pair<String, Int>>()
            stack.add(rootId to 0)
            while (stack.isNotEmpty() && !cancelFlag.get() && count < 4000) {
                val (docId, depth) = stack.removeFirst()
                if (depth > 8) continue
                val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, docId)
                val proj = arrayOf(
                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                    DocumentsContract.Document.COLUMN_MIME_TYPE,
                    DocumentsContract.Document.COLUMN_SIZE,
                    DocumentsContract.Document.COLUMN_LAST_MODIFIED
                )
                try {
                    cr.query(childrenUri, proj, null, null, null)?.use { c ->
                        val idIdx = c.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                        val nameIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                        val mimeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
                        val sizeIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
                        val modIdx = c.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)

                        while (c.moveToNext() && !cancelFlag.get()) {
                            val childId = c.getString(idIdx)
                            val childName = if (nameIdx >= 0) c.getString(nameIdx) ?: childId else childId
                            val mime = if (mimeIdx >= 0) c.getString(mimeIdx) ?: "" else ""
                            val size = if (sizeIdx >= 0) max(0L, c.getLong(sizeIdx)) else 0L
                            val modMs = if (modIdx >= 0) c.getLong(modIdx) else 0L
                            val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, childId)

                            if (mime == DocumentsContract.Document.MIME_TYPE_DIR) {
                                // Skip OS-protected Android subdirectories cleanly
                                if (childId.contains("/Android/data") || childId.contains("/Android/obb")) continue
                                stack.add(childId to depth + 1)
                                if (isSafDirEmpty(cr, treeUri, childId)) {
                                    onEmptyFolder(
                                        ScannedRecord(
                                            id = "saf:$docUri",
                                            uriString = docUri.toString(),
                                            path = childId,
                                            name = childName,
                                            sizeBytes = 0L,
                                            modifiedMillis = modMs,
                                            category = "folder",
                                            bucketName = extractSafDisplayName(treeUri),
                                            mimeType = mime,
                                            source = "saf"
                                        )
                                    )
                                }
                            } else {
                                count++
                                val ext = childName.substringAfterLast('.', "").lowercase()
                                val cat = when {
                                    ext in APK_EXTENSIONS -> "apk"
                                    ext in DOC_EXTENSIONS -> "document"
                                    ext in JUNK_EXTENSIONS -> "junk"
                                    mime.startsWith("image/") -> "image"
                                    mime.startsWith("video/") -> "video"
                                    mime.startsWith("audio/") -> "audio"
                                    else -> "download"
                                }
                                onFile(
                                    ScannedRecord(
                                        id = "saf:$docUri",
                                        uriString = docUri.toString(),
                                        path = childId,
                                        name = childName,
                                        sizeBytes = size,
                                        modifiedMillis = modMs,
                                        category = cat,
                                        bucketName = extractSafDisplayName(treeUri),
                                        mimeType = mime,
                                        source = "saf"
                                    )
                                )
                            }
                        }
                    }
                } catch (_: Exception) {}
            }
        }
        return count
    }

    private fun isSafDirEmpty(cr: ContentResolver, treeUri: Uri, docId: String): Boolean {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, docId)
        return try {
            cr.query(childrenUri, arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID), null, null, null)?.use { c ->
                !c.moveToFirst()
            } ?: false
        } catch (_: Exception) {
            false
        }
    }

    // -------------------------------------------------------------------------
    // Real Content Hashing (Exact Duplicates) & dHash/Laplacian (Visual Sim + Blur)
    // -------------------------------------------------------------------------

    private fun hashAndGroupRecords(
        cr: ContentResolver,
        sizeBuckets: List<List<ScannedRecord>>,
        onProgress: (Int, Int) -> Unit
    ): List<Map<String, Any?>> {
        val outGroups = arrayListOf<Map<String, Any?>>()
        var processed = 0
        val total = sizeBuckets.sumOf { it.size }
        for (bucket in sizeBuckets) {
            if (cancelFlag.get()) break
            // Fast head+tail pre-hash for files > 512KB to eliminate non-matches in milliseconds
            val byHash = hashMapOf<String, MutableList<ScannedRecord>>()
            for (rec in bucket) {
                if (cancelFlag.get()) break
                processed++
                onProgress(processed, total)
                val digest = computeSha256(cr, rec)
                if (digest != null) {
                    rec.sha256 = digest
                    byHash.getOrPut(digest) { arrayListOf() }.add(rec)
                }
            }
            for ((hash, items) in byHash) {
                if (items.size >= 2) {
                    val sorted = items.sortedByDescending { it.modifiedMillis }
                    val reclaimable = sorted.drop(1).sumOf { it.sizeBytes }
                    outGroups.add(
                        mapOf(
                            "groupId" to "dup_${hash.take(12)}",
                            "kind" to "exact",
                            "category" to sorted.first().category,
                            "hash" to hash,
                            "reclaimableBytes" to reclaimable,
                            "items" to sorted.mapIndexed { idx, r ->
                                r.toMap(if (idx == 0) "Newest Copy" else "Duplicate Copy")
                            }
                        )
                    )
                }
            }
        }
        return outGroups.sortedByDescending { (it["reclaimableBytes"] as? Number)?.toLong() ?: 0L }
    }

    private fun computeSha256(cr: ContentResolver, rec: ScannedRecord): String? {
        return try {
            val md = MessageDigest.getInstance("SHA-256")
            val stream = if (rec.source == "app_file") {
                File(rec.path ?: "").inputStream()
            } else {
                cr.openInputStream(Uri.parse(rec.uriString))
            } ?: return null

            stream.use { input ->
                val buf = ByteArray(16384)
                var read = input.read(buf)
                var totalRead = 0L
                // Full-file SHA-256: a sampled hash must never be sold
                // as "exact duplicate" for large videos.
                while (read != -1) {
                    if (cancelFlag.get()) return null
                    md.update(buf, 0, read)
                    totalRead += read
                    read = input.read(buf)
                }
                md.update(rec.sizeBytes.toString().toByteArray())
            }
            md.digest().joinToString("") { "%02x".format(it) }
        } catch (_: Exception) {
            null
        }
    }

    private fun computeVisualSignature(cr: ContentResolver, rec: ScannedRecord) {
        try {
            val bmp = decodeStreamThumbnail(Uri.parse(rec.uriString), 96) ?: return
            try {
                // 1) 64-bit Difference Hash (9x8 downscale)
                val scaled = Bitmap.createScaledBitmap(bmp, 9, 8, true)
                var dHash = 0L
                var bit = 0
                for (y in 0 until 8) {
                    for (x in 0 until 8) {
                        val c1 = scaled.getPixel(x, y)
                        val c2 = scaled.getPixel(x + 1, y)
                        val l1 = (((c1 shr 16) and 0xff) * 30 + ((c1 shr 8) and 0xff) * 59 + (c1 and 0xff) * 11)
                        val l2 = (((c2 shr 16) and 0xff) * 30 + ((c2 shr 8) and 0xff) * 59 + (c2 and 0xff) * 11)
                        if (l1 < l2) dHash = dHash or (1L shl bit)
                        bit++
                    }
                }
                scaled.recycle()
                rec.dHash = dHash

                // 2) Laplacian Focus Sharpness Variance on scaled 48x48 patch
                val patch = Bitmap.createScaledBitmap(bmp, 48, 48, true)
                val gray = DoubleArray(48 * 48)
                var minG = 255.0
                var maxG = 0.0
                for (y in 0 until 48) {
                    for (x in 0 until 48) {
                        val px = patch.getPixel(x, y)
                        val g = (((px shr 16) and 0xff) * 0.299 + ((px shr 8) and 0xff) * 0.587 + (px and 0xff) * 0.114)
                        gray[y * 48 + x] = g
                        if (g < minG) minG = g
                        if (g > maxG) maxG = g
                    }
                }
                patch.recycle()

                if (maxG - minG < 20.0) {
                    // Solid wallpaper / uniform graphic; do not falsely mark blurry
                    rec.blurScore = 100.0
                } else {
                    var sum = 0.0
                    var sumSq = 0.0
                    var n = 0
                    for (y in 1 until 47) {
                        for (x in 1 until 47) {
                            val lap = (4.0 * gray[y * 48 + x]) -
                                gray[(y - 1) * 48 + x] -
                                gray[(y + 1) * 48 + x] -
                                gray[y * 48 + (x - 1)] -
                                gray[y * 48 + (x + 1)]
                            sum += lap
                            sumSq += lap * lap
                            n++
                        }
                    }
                    val mean = sum / max(1, n)
                    val variance = (sumSq / max(1, n)) - (mean * mean)
                    rec.blurScore = max(0.0, variance)
                }
            } finally {
                if (!bmp.isRecycled) bmp.recycle()
            }
        } catch (_: Exception) {}
    }

    private fun clusterSimilarPhotos(
        records: List<ScannedRecord>,
        exactGroups: List<Map<String, Any?>>
    ): List<Map<String, Any?>> {
        val exactIds = hashSetOf<String>()
        for (g in exactGroups) {
            val items = g["items"] as? List<*> ?: continue
            for (it in items) {
                val id = (it as? Map<*, *>)?.get("id")?.toString()
                if (id != null) exactIds.add(id)
            }
        }
        val candidates = records.filter { it.dHash != null }
        val n = candidates.size
        val visited = BooleanArray(n)
        val outGroups = arrayListOf<Map<String, Any?>>()

        for (i in 0 until n) {
            if (visited[i]) continue
            val base = candidates[i]
            val baseHash = base.dHash ?: continue
            val cluster = arrayListOf(base)
            visited[i] = true

            for (j in i + 1 until n) {
                if (visited[j]) continue
                val other = candidates[j]
                val otherHash = other.dHash ?: continue
                val dist = java.lang.Long.bitCount(baseHash xor otherHash)
                if (dist <= 6) {
                    visited[j] = true
                    cluster.add(other)
                }
            }

            if (cluster.size >= 2) {
                // Skip pure duplicates already shown identically in Exact Duplicates
                val nonExact = cluster.any { it.id !in exactIds }
                if (!nonExact && exactIds.isNotEmpty()) continue

                val sorted = cluster.sortedWith(
                    compareByDescending<ScannedRecord> { it.blurScore ?: 0.0 }
                        .thenByDescending { it.width.toLong() * it.height.toLong() }
                        .thenByDescending { it.sizeBytes }
                )
                val reclaimable = sorted.drop(1).sumOf { it.sizeBytes }
                outGroups.add(
                    mapOf(
                        "groupId" to "sim_${base.id.hashCode()}",
                        "kind" to "similar",
                        "category" to "image",
                        "hash" to baseHash.toString(16),
                        "reclaimableBytes" to reclaimable,
                        "items" to sorted.mapIndexed { idx, r ->
                            r.toMap(if (idx == 0) "Sharpest Best Shot" else "Similar Photo")
                        }
                    )
                )
            }
        }
        return outGroups.sortedByDescending { (it["reclaimableBytes"] as? Number)?.toLong() ?: 0L }
    }

    // -------------------------------------------------------------------------
    // Safe User-Confirmed Deletion (MediaStore createDeleteRequest + SAF + App Files)
    // -------------------------------------------------------------------------

    fun deleteItems(rawItems: List<Map<String, Any?>>, result: MethodChannel.Result) {
        if (pendingDeleteResult != null) {
            result.error("BUSY", "Another delete operation is active", null)
            return
        }
        val targets = rawItems.mapNotNull { m ->
            val id = m["id"]?.toString() ?: return@mapNotNull null
            val uri = m["uri"]?.toString() ?: ""
            val path = m["path"]?.toString()
            val source = m["source"]?.toString() ?: "media"
            val sizeBytes = (m["sizeBytes"] as? Number)?.toLong() ?: 0L
            val isFolder = m["category"]?.toString() == "folder"
            DeleteTarget(id, uri, path, source, sizeBytes, isFolder)
        }
        if (targets.isEmpty()) {
            result.success(
                mapOf(
                    "deletedIds" to emptyList<String>(),
                    "failedIds" to emptyList<String>(),
                    "freedBytes" to 0L,
                    "cancelled" to false
                )
            )
            return
        }

        pendingDeleteResult = result
        deleteSucceededIds.clear()
        deleteFailedIds.clear()
        deleteFreedBytes = 0L

        Thread {
            val cr = activity.contentResolver
            val mediaTargets = arrayListOf<DeleteTarget>()

            for (t in targets) {
                when (t.source) {
                    "app_file" -> {
                        val f = File(t.path ?: Uri.parse(t.uriString).path ?: "")
                        if (f.exists() && f.delete()) {
                            deleteSucceededIds.add(t.id)
                            deleteFreedBytes += max(0L, t.sizeBytes)
                        } else {
                            deleteFailedIds.add(t.id)
                        }
                    }

                    "saf" -> {
                        try {
                            val deleted = DocumentsContract.deleteDocument(cr, Uri.parse(t.uriString))
                            if (deleted) {
                                deleteSucceededIds.add(t.id)
                                deleteFreedBytes += max(0L, t.sizeBytes)
                            } else {
                                deleteFailedIds.add(t.id)
                            }
                        } catch (_: Exception) {
                            deleteFailedIds.add(t.id)
                        }
                    }

                    else -> mediaTargets.add(t)
                }
            }

            if (mediaTargets.isEmpty()) {
                val res = pendingDeleteResult
                pendingDeleteResult = null
                mainHandler.post {
                    res?.success(
                        mapOf(
                            "deletedIds" to deleteSucceededIds.toList(),
                            "failedIds" to deleteFailedIds.toList(),
                            "freedBytes" to deleteFreedBytes,
                            "cancelled" to false
                        )
                    )
                }
                return@Thread
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pendingBatchTargets = mediaTargets
                val uris = mediaTargets.map { Uri.parse(it.uriString) }
                mainHandler.post {
                    try {
                        val pi = MediaStore.createDeleteRequest(cr, uris)
                        activity.startIntentSenderForResult(
                            pi.intentSender,
                            REQ_MEDIA_DELETE,
                            null,
                            0,
                            0,
                            0
                        )
                    } catch (_: Exception) {
                        val res = pendingDeleteResult
                        pendingDeleteResult = null
                        deleteFailedIds.addAll(mediaTargets.map { it.id })
                        pendingBatchTargets = emptyList()
                        res?.success(
                            mapOf(
                                "deletedIds" to deleteSucceededIds.toList(),
                                "failedIds" to deleteFailedIds.toList(),
                                "freedBytes" to deleteFreedBytes,
                                "cancelled" to false
                            )
                        )
                    }
                }
            } else {
                pendingQTargets = ArrayList(mediaTargets)
                mainHandler.post { processNextQDelete() }
            }
        }.start()
    }

    /**
     * Moves MediaStore items to the Android system trash (API 30+,
     * MediaStore.createTrashRequest): recoverable from the system
     * Files/Gallery trash for ~30 days, and space is NOT freed until
     * the trash empties — the Dart side says so honestly. SAF and
     * app-private files have no system trash and are reported failed
     * here, never silently deleted instead.
     */
    fun trashItems(rawItems: List<Map<String, Any?>>, result: MethodChannel.Result) {
        if (pendingTrashResult != null || pendingDeleteResult != null) {
            result.error("BUSY", "Another delete/trash operation is active", null)
            return
        }
        val targets = rawItems.mapNotNull { m ->
            val id = m["id"]?.toString() ?: return@mapNotNull null
            DeleteTarget(
                id,
                m["uri"]?.toString() ?: "",
                m["path"]?.toString(),
                m["source"]?.toString() ?: "media",
                (m["sizeBytes"] as? Number)?.toLong() ?: 0L,
                m["category"]?.toString() == "folder"
            )
        }
        val mediaTargets = targets.filter { it.source == "media" && !it.isFolder }
        val unsupported = targets.filter { it !in mediaTargets }.map { it.id }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || mediaTargets.isEmpty()) {
            result.success(
                mapOf(
                    "trashedIds" to emptyList<String>(),
                    "failedIds" to targets.map { it.id },
                    "cancelled" to false
                )
            )
            return
        }
        pendingTrashResult = result
        pendingTrashTargets = mediaTargets
        pendingTrashUnsupportedIds = unsupported
        try {
            val pi = MediaStore.createTrashRequest(
                activity.contentResolver,
                mediaTargets.map { Uri.parse(it.uriString) },
                true
            )
            activity.startIntentSenderForResult(
                pi.intentSender,
                REQ_MEDIA_TRASH,
                null,
                0,
                0,
                0
            )
        } catch (_: Exception) {
            pendingTrashResult = null
            pendingTrashTargets = emptyList()
            pendingTrashUnsupportedIds = emptyList()
            result.success(
                mapOf(
                    "trashedIds" to emptyList<String>(),
                    "failedIds" to targets.map { it.id },
                    "cancelled" to false
                )
            )
        }
    }

    private var pendingTrashUnsupportedIds: List<String> = emptyList()

    private fun isUriTrashed(uri: Uri): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        return try {
            activity.contentResolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns.IS_TRASHED),
                null,
                null,
                null
            )?.use { c ->
                c.moveToFirst() && c.getInt(0) == 1
            } ?: false
        } catch (_: Exception) {
            false
        }
    }

    private fun processNextQDelete() {
        val cr = activity.contentResolver
        while (pendingQTargets.isNotEmpty()) {
            val target = pendingQTargets[0]
            try {
                val rows = cr.delete(Uri.parse(target.uriString), null, null)
                pendingQTargets.removeAt(0)
                if (rows > 0) {
                    deleteSucceededIds.add(target.id)
                    deleteFreedBytes += max(0L, target.sizeBytes)
                } else {
                    deleteFailedIds.add(target.id)
                }
            } catch (sec: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && sec is RecoverableSecurityException) {
                    try {
                        activity.startIntentSenderForResult(
                            sec.userAction.actionIntent.intentSender,
                            REQ_Q_RECOVERABLE_DELETE,
                            null,
                            0,
                            0,
                            0
                        )
                        return
                    } catch (_: Exception) {
                        pendingQTargets.removeAt(0)
                        deleteFailedIds.add(target.id)
                    }
                } else {
                    pendingQTargets.removeAt(0)
                    deleteFailedIds.add(target.id)
                }
            } catch (_: Exception) {
                pendingQTargets.removeAt(0)
                deleteFailedIds.add(target.id)
            }
        }

        val res = pendingDeleteResult
        pendingDeleteResult = null
        res?.success(
            mapOf(
                "deletedIds" to deleteSucceededIds.toList(),
                "failedIds" to deleteFailedIds.toList(),
                "freedBytes" to deleteFreedBytes,
                "cancelled" to false
            )
        )
    }
}
