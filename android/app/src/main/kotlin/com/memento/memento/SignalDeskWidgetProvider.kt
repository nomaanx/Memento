package com.memento.memento

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class SignalDeskWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences("memento_widget_prefs", Context.MODE_PRIVATE)
            val nextTask = prefs.getString("next_task", "SignalFoundry Outreach") ?: "SignalFoundry Outreach"
            val progressPct = prefs.getInt("daily_progress_pct", 0)
            val streakDays = prefs.getInt("streak_days", 0)
            val igLimits = AppBlockerStore.getAppLimits(context)
            val igLimit = igLimits["com.instagram.android"] ?: 45
            val igUsed = ScreenTimeMethodChannel.getTodayUsageMinutes(
                context,
                listOf("com.instagram.android")
            )["com.instagram.android"] ?: 0
            val igRemaining = (igLimit - igUsed).coerceAtLeast(0)

            val views = RemoteViews(context.packageName, R.layout.signaldesk_widget)
            views.setTextViewText(R.id.widget_task_title, nextTask)
            views.setTextViewText(
                R.id.widget_stats,
                "Progress: $progressPct%  •  Streak: ${streakDays}d  •  IG Left: ${igRemaining}m"
            )

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
