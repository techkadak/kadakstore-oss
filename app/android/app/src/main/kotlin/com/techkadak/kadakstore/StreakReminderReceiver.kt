package com.techkadak.kadakstore

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.util.Calendar

class StreakReminderReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        val kind = intent?.getStringExtra("kind") ?: "daily"
        val title = intent?.getStringExtra("title")
            ?: if (kind == "risk") "Your Tech Kadak Streak Is Waiting!" else "Daily Tech Learn Ready"
        val body = intent?.getStringExtra("body")
            ?: if (kind == "risk") {
                "Complete 1 quick tip or quiz before midnight to protect your daily streak."
            } else {
                "Spend 2 minutes learning today's Android & open-source tip to extend your streak!"
            }
        val notifId = if (kind == "risk") 7702 else 7701
        NotificationHelper.showStreakNotification(context.applicationContext, notifId, title, body)
    }

    companion object {
        private const val REQ_DAILY = 7701
        private const val REQ_RISK = 7702

        fun scheduleDailyReminders(
            context: Context,
            dailyEnabled: Boolean,
            dailyHour: Int,
            dailyMinute: Int,
            riskEnabled: Boolean
        ) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            if (dailyEnabled) {
                val cal = Calendar.getInstance().apply {
                    set(Calendar.HOUR_OF_DAY, dailyHour.coerceIn(0, 23))
                    set(Calendar.MINUTE, dailyMinute.coerceIn(0, 59))
                    set(Calendar.SECOND, 0)
                    if (timeInMillis <= System.currentTimeMillis()) {
                        add(Calendar.DAY_OF_YEAR, 1)
                    }
                }
                val pi = buildPendingIntent(
                    context,
                    REQ_DAILY,
                    "daily",
                    "Daily Tech Learn Ready",
                    "Learn 1 fresh Android / Open-Source lesson & keep your Tech Kadak streak growing!"
                )
                am.setInexactRepeating(
                    AlarmManager.RTC_WAKEUP,
                    cal.timeInMillis,
                    AlarmManager.INTERVAL_DAY,
                    pi
                )
            } else {
                am.cancel(buildPendingIntent(context, REQ_DAILY, "daily", "", ""))
            }

            if (riskEnabled) {
                val calRisk = Calendar.getInstance().apply {
                    set(Calendar.HOUR_OF_DAY, 21)
                    set(Calendar.MINUTE, 15)
                    set(Calendar.SECOND, 0)
                    if (timeInMillis <= System.currentTimeMillis()) {
                        add(Calendar.DAY_OF_YEAR, 1)
                    }
                }
                val piRisk = buildPendingIntent(
                    context,
                    REQ_RISK,
                    "risk",
                    "Streak Alert • 3 Hours Left Today",
                    "Complete 1 quick daily quiz or tutorial so your Tech Kadak streak stays unbroken!"
                )
                am.setInexactRepeating(
                    AlarmManager.RTC_WAKEUP,
                    calRisk.timeInMillis,
                    AlarmManager.INTERVAL_DAY,
                    piRisk
                )
            } else {
                am.cancel(buildPendingIntent(context, REQ_RISK, "risk", "", ""))
            }
        }

        private fun buildPendingIntent(
            context: Context,
            reqCode: Int,
            kind: String,
            title: String,
            body: String
        ): PendingIntent {
            val intent = Intent(context.applicationContext, StreakReminderReceiver::class.java).apply {
                putExtra("kind", kind)
                if (title.isNotEmpty()) putExtra("title", title)
                if (body.isNotEmpty()) putExtra("body", body)
            }
            return PendingIntent.getBroadcast(
                context.applicationContext,
                reqCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
