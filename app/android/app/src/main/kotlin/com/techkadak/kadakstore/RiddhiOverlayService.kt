package com.techkadak.kadakstore

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat

class RiddhiOverlayService : Service() {

    companion object {
        const val CHANNEL_ID = "riddhi_floating_overlay"
        const val NOTIF_ID = 4208
        const val ACTION_SHOW = "com.techkadak.kadakstore.ACTION_SHOW_OVERLAY"
        const val ACTION_HIDE = "com.techkadak.kadakstore.ACTION_HIDE_OVERLAY"
        const val ACTION_UPDATE = "com.techkadak.kadakstore.ACTION_UPDATE_OVERLAY"

        @Volatile
        var isShowing: Boolean = false
            private set
    }

    private var windowManager: WindowManager? = null
    private var rootContainer: LinearLayout? = null
    private var orbView: RiddhiFloatingCanvasView? = null
    private var expandedMenu: LinearLayout? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var isMenuOpen = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_HIDE -> {
                removeOverlay()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE -> {
                syncVisualConfig()
                return START_STICKY
            }
        }

        if (!Settings.canDrawOverlays(this)) {
            isShowing = false
            stopSelf()
            return START_NOT_STICKY
        }

        ensureNotification()
        if (rootContainer == null) {
            attachOverlay()
        } else {
            syncVisualConfig()
        }
        return START_STICKY
    }

    override fun onDestroy() {
        removeOverlay()
        super.onDestroy()
    }

    private fun ensureNotification() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            val ch = NotificationChannel(
                CHANNEL_ID,
                "Riddhi Floating Assistant",
                NotificationManager.IMPORTANCE_LOW
            )
            nm.createNotificationChannel(ch)
        }
        val hideIntent = Intent(this, RiddhiOverlayService::class.java).apply { action = ACTION_HIDE }
        val hidePi = PendingIntent.getService(
            this,
            10,
            hideIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("Riddhi Floating Orb Active")
            .setContentText("Tap orb to speak • Long-press for quick controls")
            .setOngoing(true)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Hide", hidePi)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(NOTIF_ID, notif)
        }
    }

    private fun attachOverlay() {
        val wm = getSystemService(WINDOW_SERVICE) as WindowManager
        windowManager = wm
        val prefs = getSharedPreferences("riddhi_overlay_prefs", Context.MODE_PRIVATE)
        val startX = prefs.getInt("posX", 40)
        val startY = prefs.getInt("posY", 420)

        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = startX
            y = startY
        }
        layoutParams = lp

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val orb = RiddhiFloatingCanvasView(this).apply {
            variantIndex = prefs.getInt("variantIndex", 0)
            glowIntensity = prefs.getFloat("glowIntensity", 0.9f)
            animSpeed = prefs.getFloat("animSpeed", 1.0f)
            alpha = prefs.getFloat("transparency", 0.95f)
        }
        orbView = orb
        container.addView(orb, LinearLayout.LayoutParams(154, 154))

        val menu = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            visibility = View.GONE
            setPadding(16, 10, 16, 10)
            background = GradientDrawable().apply {
                cornerRadius = 999f
                setColor(Color.parseColor("#E817102B"))
                setStroke(2, Color.parseColor("#88A77BFF"))
            }
        }
        menu.addView(makeChip("Talk") { openRiddhiVoice(activateMic = true) })
        menu.addView(makeChip("Chat") { openRiddhiChat() })
        menu.addView(makeChip("Close") {
            removeOverlay()
            stopSelf()
        })
        expandedMenu = menu
        container.addView(menu, LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).apply { marginStart = 8 })

        var initX = 0
        var initY = 0
        var touchX = 0f
        var touchY = 0f
        var moved = false
        var downTime = 0L

        orb.setOnTouchListener { _, ev ->
            when (ev.action) {
                MotionEvent.ACTION_DOWN -> {
                    initX = lp.x
                    initY = lp.y
                    touchX = ev.rawX
                    touchY = ev.rawY
                    moved = false
                    downTime = System.currentTimeMillis()
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (ev.rawX - touchX).toInt()
                    val dy = (ev.rawY - touchY).toInt()
                    if (kotlin.math.abs(dx) > 10 || kotlin.math.abs(dy) > 10) {
                        moved = true
                        lp.x = initX + dx
                        lp.y = initY + dy
                        wm.updateViewLayout(container, lp)
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (moved) {
                        prefs.edit().putInt("posX", lp.x).putInt("posY", lp.y).apply()
                    } else {
                        val heldMs = System.currentTimeMillis() - downTime
                        if (heldMs > 460) {
                            isMenuOpen = !isMenuOpen
                            expandedMenu?.visibility = if (isMenuOpen) View.VISIBLE else View.GONE
                        } else {
                            openRiddhiVoice(activateMic = true)
                        }
                    }
                    true
                }
                else -> false
            }
        }

        rootContainer = container
        wm.addView(container, lp)
        isShowing = true
    }

    private fun makeChip(label: String, onClick: () -> Unit): TextView {
        return TextView(this).apply {
            text = label
            setTextColor(Color.WHITE)
            textSize = 12f
            setPadding(18, 10, 18, 10)
            setOnClickListener {
                isMenuOpen = false
                expandedMenu?.visibility = View.GONE
                onClick()
            }
        }
    }

    private fun openRiddhiVoice(activateMic: Boolean) {
        val uri = Uri.parse("kadakstore://riddhi").buildUpon()
            .appendQueryParameter("section", "voice")
            .appendQueryParameter("automic", if (activateMic) "1" else "0")
            .build()
        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
            setPackage(packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(intent)
    }

    private fun openRiddhiChat() {
        val uri = Uri.parse("kadakstore://riddhi?section=chat")
        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
            setPackage(packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(intent)
    }

    private fun syncVisualConfig() {
        val prefs = getSharedPreferences("riddhi_overlay_prefs", Context.MODE_PRIVATE)
        orbView?.apply {
            variantIndex = prefs.getInt("variantIndex", 0)
            glowIntensity = prefs.getFloat("glowIntensity", 0.9f)
            animSpeed = prefs.getFloat("animSpeed", 1.0f)
            alpha = prefs.getFloat("transparency", 0.95f)
        }
    }

    private fun removeOverlay() {
        isShowing = false
        try {
            rootContainer?.let { windowManager?.removeView(it) }
        } catch (_: Throwable) {
        }
        rootContainer = null
        orbView = null
        expandedMenu = null
    }
}
