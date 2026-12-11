package com.techkadak.kadakstore

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class AiVoiceForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "kadak_ai_voice_session"
        const val NOTIF_ID = 4201
        const val ACTION_START = "com.techkadak.kadakstore.ACTION_START_AI_VOICE"
        const val ACTION_STOP = "com.techkadak.kadakstore.ACTION_STOP_AI_VOICE"
        const val BROADCAST_SESSION_STOPPED = "com.techkadak.kadakstore.AI_VOICE_SESSION_STOPPED"

        @Volatile
        var isRunning: Boolean = false
            private set
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            isRunning = false
            sendBroadcast(Intent(BROADCAST_SESSION_STOPPED).setPackage(packageName))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            stopSelf()
            return START_NOT_STICKY
        }

        ensureChannel()
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val openPi = openIntent?.let {
            PendingIntent.getActivity(
                this,
                1,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        val stopIntent = Intent(this, AiVoiceForegroundService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPi = PendingIntent.getService(
            this,
            2,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val statusText = intent?.getStringExtra("status") ?: "Live voice session active (user controlled)"
        val notif = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("KadakStore AI Voice")
            .setContentText(statusText)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPi)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Stop", stopPi)
            .build()

        isRunning = true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(NOTIF_ID, notif)
        }
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        super.onDestroy()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            val ch = NotificationChannel(
                CHANNEL_ID,
                "AI Live Voice Session",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Persistent indicator while background AI voice session is enabled"
            }
            nm.createNotificationChannel(ch)
        }
    }
}
