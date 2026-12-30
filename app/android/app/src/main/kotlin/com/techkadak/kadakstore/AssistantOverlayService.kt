package com.techkadak.kadakstore

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.view.Gravity
import android.view.MotionEvent
import android.view.WindowManager
import kotlin.math.abs

/**
 * Floating bubble har screen par + "Hey Meeku" wake word (opt-in).
 * Sirf tab chalta hai jab user khud ON kare aur overlay permission de.
 * Wake word Android recognizer ko baar-baar sunata hai — battery
 * khayega, isliye default OFF hai aur screen par sach likha hai.
 */
class AssistantOverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var bubble: MeekuFaceView? = null
    private var params: WindowManager.LayoutParams? = null
    private var recognizer: SpeechRecognizer? = null
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var wakeEnabled = false
    @Volatile private var stopped = false

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        stopped = false
        startForegroundNotification()
        showBubble()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        wakeEnabled = intent?.getBooleanExtra(EXTRA_WAKE, false) == true ||
            prefs().getBoolean("wake_word", false)
        if (wakeEnabled) startWakeListening() else stopWakeListening()
        return START_STICKY
    }

    override fun onDestroy() {
        stopped = true
        stopWakeListening()
        bubble?.let { try { windowManager?.removeView(it) } catch (_: Exception) {} }
        bubble = null
        super.onDestroy()
    }

    private fun prefs() = getSharedPreferences("assistant", Context.MODE_PRIVATE)

    private fun startForegroundNotification() {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "MEEKU Assistant", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val open = PendingIntent.getActivity(
            this, 0,
            Intent(this, AssistantWakeActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE
        )
        val notification: Notification = Notification.Builder(this, CHANNEL)
            .setContentTitle("MEEKU yahin hai")
            .setContentText("Floating bubble tap karo, ya band karne ke liye app kholo")
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentIntent(open)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIF_ID, notification)
        }
    }

    private fun showBubble() {
        if (!Settings.canDrawOverlays(this)) { stopSelf(); return }
        val wm = getSystemService(WindowManager::class.java)
        windowManager = wm
        val size = (76 * resources.displayMetrics.density).toInt()
        val p = WindowManager.LayoutParams(
            size, size,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = resources.displayMetrics.widthPixels - size - 24
            y = resources.displayMetrics.heightPixels / 3
        }
        params = p
        val view = MeekuFaceView(this)
        var downX = 0f; var downY = 0f; var startX = 0; var startY = 0; var moved = false
        view.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX; downY = event.rawY
                    startX = p.x; startY = p.y; moved = false; true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - downX).toInt()
                    val dy = (event.rawY - downY).toInt()
                    if (abs(dx) + abs(dy) > 12) moved = true
                    p.x = startX + dx; p.y = startY + dy
                    try { wm.updateViewLayout(view, p) } catch (_: Exception) {}
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!moved) openWake()
                    true
                }
                else -> false
            }
        }
        bubble = view
        try { wm.addView(view, p) } catch (_: Exception) { stopSelf() }
    }

    private fun openWake() {
        startActivity(
            Intent(this, AssistantWakeActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
    }

    // ---- "Hey Meeku" wake word (opt-in, battery khayega) ----
    private fun startWakeListening() {
        main.post {
            if (stopped || !wakeEnabled) return@post
            if (!SpeechRecognizer.isRecognitionAvailable(this)) return@post
            recognizer?.destroy()
            recognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
                setRecognitionListener(object : RecognitionListener {
                    override fun onResults(results: Bundle?) {
                        val text = results
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            ?.firstOrNull()?.lowercase().orEmpty()
                        if (text.contains("meeku") || text.contains("miku") ||
                            text.contains("hey meeku")
                        ) {
                            openWake()
                        }
                        restartWake()
                    }
                    override fun onError(error: Int) { restartWake() }
                    override fun onReadyForSpeech(params: Bundle?) {}
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {}
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {}
                    override fun onPartialResults(partialResults: Bundle?) {}
                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
            }
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "hi-IN")
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
            }
            try { recognizer?.startListening(intent) } catch (_: Exception) { restartWake() }
        }
    }

    private fun restartWake() {
        if (stopped || !wakeEnabled) return
        main.postDelayed({ startWakeListening() }, 700)
    }

    private fun stopWakeListening() {
        main.post {
            try { recognizer?.stopListening() } catch (_: Exception) {}
            try { recognizer?.destroy() } catch (_: Exception) {}
            recognizer = null
        }
    }

    companion object {
        const val EXTRA_WAKE = "wake"
        private const val CHANNEL = "meeku_assistant"
        private const val NOTIF_ID = 4712

        fun start(context: Context, wake: Boolean) {
            val intent = Intent(context, AssistantOverlayService::class.java)
                .putExtra(EXTRA_WAKE, wake)
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent)
            else context.startService(intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AssistantOverlayService::class.java))
        }
    }
}
