package com.techkadak.kadakstore

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.util.Calendar

/// 2027 App of the Day (v3.23.0): roz subah 9 baje notification.
/// App ka naam Flutter side SharedPreferences mein rakhta hai
/// (flutter.kadak2027_app_of_day) — app aakhri baar khula tha
/// tab ka naam hoga, isliye naam na mile toh aam sandesh jata hai.
class DailyAppReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        val prefs = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        )
        val appName = prefs.getString("flutter.kadak2027_app_of_day", null)
        val title = "🏆 Aaj ka App taiyaar hai"
        val body = if (!appName.isNullOrBlank()) {
            "Aaj ka App: $appName — aur Roz ke 5 apps KadakStore mein dekho!"
        } else {
            "App of the Day aur Roz ke 5 apps KadakStore mein dekho!"
        }
        NotificationHelper.showStreakNotification(
            context.applicationContext,
            NOTIF_ID,
            title,
            body
        )
    }

    companion object {
        private const val NOTIF_ID = 7801
        private const val REQ_DAILY_APP = 7801

        fun scheduleDaily(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE)
                as? AlarmManager ?: return
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 9)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }
            val intent = Intent(
                context.applicationContext,
                DailyAppReceiver::class.java
            )
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
            val pi = PendingIntent.getBroadcast(
                context,
                REQ_DAILY_APP,
                intent,
                flags
            )
            am.setInexactRepeating(
                AlarmManager.RTC_WAKEUP,
                cal.timeInMillis,
                AlarmManager.INTERVAL_DAY,
                pi
            )
        }
    }
}
