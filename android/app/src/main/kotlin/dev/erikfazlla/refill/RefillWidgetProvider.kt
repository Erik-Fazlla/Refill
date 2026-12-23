package dev.erikfazlla.refill

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/** Home-screen widget: today's total, progress, next checkpoint, two quick buttons. */
class RefillWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    draw(context, appWidgetManager, appWidgetIds, widgetData)
    // Taps left over from a killed process.
    if (WidgetTaps.pending(context).isNotEmpty()) goAsync()?.let { WidgetTaps.log(context, it) }
  }

  companion object {
    /** Redraws every placed widget from the stored state. */
    fun render(context: Context) {
      val manager = AppWidgetManager.getInstance(context)
      val ids = manager.getAppWidgetIds(ComponentName(context, RefillWidgetProvider::class.java))
      draw(context, manager, ids, HomeWidgetPlugin.getData(context))
    }

    private fun draw(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
      // After the logical day ends the stored numbers belong to yesterday.
      val dayEndsAt = data.getString("dayEndsAt", null)?.toLongOrNull() ?: Long.MAX_VALUE
      val stale = System.currentTimeMillis() >= dayEndsAt
      val hasData = data.contains("total")
      val saving = WidgetTaps.pending(context).isNotEmpty()

      ids.forEach { id ->
        val views = RemoteViews(context.packageName, R.layout.refill_widget).apply {
          setTextViewText(R.id.widget_total, if (stale || !hasData) "0" else data.getString("total", "0"))
          setTextViewText(R.id.widget_goal, data.getString("goal", "ml") ?: "ml")
          setProgressBar(
              R.id.widget_progress, 100,
              if (stale) 0 else data.getString("progress", "0")?.toIntOrNull() ?: 0, false)
          setTextViewText(
              R.id.widget_next,
              when {
                !hasData -> "Open Refill to set up"
                saving -> "Saving…"
                stale -> "New day: open Refill"
                else -> data.getString("next", "") ?: ""
              })
          setOnClickPendingIntent(
              R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
          setOnClickPendingIntent(R.id.widget_emptied, WidgetTaps.intent(context, "emptied"))
          setOnClickPendingIntent(R.id.widget_glass, WidgetTaps.intent(context, "glass"))
        }
        manager.updateAppWidget(id, views)
      }
    }
  }
}
