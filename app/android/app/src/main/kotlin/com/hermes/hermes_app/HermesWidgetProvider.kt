package com.hermes.hermes_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/// Home screen widget: mascot picture, today's screen time and goals done today.
/// The Flutter app saves the values (HomeWidgetService.dart); here we only draw them.
class HermesWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val mascotImage = when (widgetData.getString("mascot_state", "neutral")) {
            "happy" -> R.drawable.widget_mascot_happy
            "sad" -> R.drawable.widget_mascot_sad
            "excited" -> R.drawable.widget_mascot_excited
            "sleepy" -> R.drawable.widget_mascot_sleepy
            else -> R.drawable.widget_mascot_neutral
        }
        val screenMinutes = widgetData.getInt("screen_time_minutes", 0)
        val goalsDone = widgetData.getInt("goals_done", 0)
        val goalsTotal = widgetData.getInt("goals_total", 0)

        val openApp = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.hermes_widget).apply {
                setImageViewResource(R.id.widget_mascot, mascotImage)
                setTextViewText(R.id.widget_screen_time, formatMinutes(screenMinutes))
                setTextViewText(R.id.widget_goals, "$goalsDone/$goalsTotal")
                setOnClickPendingIntent(R.id.widget_root, openApp)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun formatMinutes(minutes: Int): String {
        val hours = minutes / 60
        val rest = minutes % 60
        return if (hours > 0) "${hours}h ${rest}m" else "${rest}m"
    }
}
