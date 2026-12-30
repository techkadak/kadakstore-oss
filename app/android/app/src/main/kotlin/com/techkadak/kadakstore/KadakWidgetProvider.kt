package com.techkadak.kadakstore

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.widget.RemoteViews

// #28: Android Home Screen Widget
class KadakWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            val intent = Intent(context, MainActivity::class.java)
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pending = PendingIntent.getActivity(context, 0, intent, flags)
            val views = RemoteViews(context.packageName, R.layout.kadak_widget)
            // 2027 App of the Day: Flutter side naam rakhta hai.
            val prefs = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            val appName = prefs.getString(
                "flutter.kadak2027_app_of_day",
                null
            )
            if (!appName.isNullOrBlank()) {
                views.setTextViewText(
                    R.id.widget_title,
                    "🏆 Aaj ka App: $appName"
                )
                views.setTextViewText(
                    R.id.widget_subtitle,
                    "Roz ke 5 apps KadakStore mein dekho"
                )
            }
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            fun deepLink(route: String, code: Int): PendingIntent {
                val deep = Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("kadakstore://open/" + route),
                    context,
                    MainActivity::class.java
                )
                return PendingIntent.getActivity(context, code, deep, flags)
            }
            views.setOnClickPendingIntent(R.id.widget_search, deepLink("search", 1))
            views.setOnClickPendingIntent(R.id.widget_downloads, deepLink("downloads", 2))
            views.setOnClickPendingIntent(R.id.widget_settings, deepLink("settings", 3))
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
