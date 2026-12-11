package com.techkadak.kadakstore

import android.content.Context
import android.content.pm.PackageManager
import io.flutter.plugin.common.MethodChannel
import rikka.shizuku.Shizuku

class ShizukuBridge(private val context: Context) {

    companion object {
        private const val SHIZUKU_PACKAGE = "moe.shizuku.privileged.api"
        private const val REQ_SHIZUKU_PERMISSION = 9240
    }

    @Volatile
    private var binderAlive = false
    private var pendingPermResult: MethodChannel.Result? = null
    private var listenersRegistered = false

    private val binderReceivedListener = Shizuku.OnBinderReceivedListener {
        binderAlive = true
    }

    private val binderDeadListener = Shizuku.OnBinderDeadListener {
        binderAlive = false
    }

    private val permissionResultListener = Shizuku.OnRequestPermissionResultListener { requestCode, grantResult ->
        if (requestCode == REQ_SHIZUKU_PERMISSION) {
            val res = pendingPermResult
            pendingPermResult = null
            res?.success(grantResult == PackageManager.PERMISSION_GRANTED)
        }
    }

    fun attachListeners() {
        if (listenersRegistered) return
        listenersRegistered = true
        try {
            Shizuku.addBinderReceivedListenerSticky(binderReceivedListener)
            Shizuku.addBinderDeadListener(binderDeadListener)
            Shizuku.addRequestPermissionResultListener(permissionResultListener)
        } catch (_: Throwable) {
        }
    }

    fun detachListeners() {
        if (!listenersRegistered) return
        listenersRegistered = false
        try {
            Shizuku.removeBinderReceivedListener(binderReceivedListener)
            Shizuku.removeBinderDeadListener(binderDeadListener)
            Shizuku.removeRequestPermissionResultListener(permissionResultListener)
        } catch (_: Throwable) {
        }
    }

    fun isInstalled(): Boolean {
        return try {
            context.packageManager.getPackageInfo(SHIZUKU_PACKAGE, 0)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun getStatus(): Map<String, Any?> {
        val installed = isInstalled()
        val running = try {
            Shizuku.pingBinder()
        } catch (_: Throwable) {
            false
        }
        val preV11 = try {
            running && Shizuku.isPreV11()
        } catch (_: Throwable) {
            false
        }
        val authorized = if (running && !preV11) {
            try {
                Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
            } catch (_: Throwable) {
                false
            }
        } else {
            false
        }
        val uid = if (running) {
            try {
                Shizuku.getUid()
            } catch (_: Throwable) {
                -1
            }
        } else {
            -1
        }
        val apiVersion = if (running) {
            try {
                Shizuku.getVersion()
            } catch (_: Throwable) {
                -1
            }
        } else {
            -1
        }
        return mapOf(
            "installed" to installed,
            "running" to running,
            "authorized" to authorized,
            "preV11" to preV11,
            "uid" to uid,
            "version" to apiVersion
        )
    }

    fun requestPermission(result: MethodChannel.Result) {
        val running = try {
            Shizuku.pingBinder()
        } catch (_: Throwable) {
            false
        }
        if (!running) {
            result.success(false)
            return
        }
        try {
            if (Shizuku.isPreV11()) {
                result.success(false)
                return
            }
            if (Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED) {
                result.success(true)
                return
            }
            pendingPermResult?.success(false)
            pendingPermResult = result
            Shizuku.requestPermission(REQ_SHIZUKU_PERMISSION)
        } catch (_: Throwable) {
            pendingPermResult = null
            result.success(false)
        }
    }

    fun openShizukuApp(): Boolean {
        return InstalledAppsBridge.launchApp(context, SHIZUKU_PACKAGE)
    }
}
