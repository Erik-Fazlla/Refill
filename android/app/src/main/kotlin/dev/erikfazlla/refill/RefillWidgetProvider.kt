package dev.erikfazlla.refill

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Home-screen widget: today's total, progress, next checkpoint, two quick buttons. */
class RefillWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    // After the logical day ends the stored numbers belong to yesterday.
    val dayEndsAt = widgetData.getString("dayEndsAt", null)?.toLongOrNull() ?: Long.MAX_VALUE
    val stale = System.currentTimeMillis() >= dayEndsAt
    val hasData = widgetData.contains("total")

    appWidgetIds.forEach { id ->
      val views = RemoteViews(context.packageName, R.layout.refill_widget).apply {
        setTextViewText(R.id.widget_total, if (stale || !hasData) "0" else widgetData.getString("total", "0"))
        setTextViewText(R.id.widget_goal, widgetData.getString("goal", "ml") ?: "ml")
        setProgressBar(
            R.id.widget_progress, 100,
            if (stale) 0 else widgetData.getString("progress", "0")?.toIntOrNull() ?: 0, false)
        setTextViewText(
            R.id.widget_next,
            when {
              !hasData -> "Open Refill to set up"
              stale -> "New day: open Refill"
              else -> widgetData.getString("next", "") ?: ""
            })
        setOnClickPendingIntent(
            R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
        setOnClickPendingIntent(
            R.id.widget_emptied,
            HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("refill://emptied")))
        setOnClickPendingIntent(
            R.id.widget_glass,
            HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("refill://glass")))
      }
      appWidgetManager.updateAppWidget(id, views)
    }
  }
}
