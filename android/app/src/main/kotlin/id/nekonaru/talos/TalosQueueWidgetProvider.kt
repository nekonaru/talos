package id.nekonaru.talos

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * Home-screen widget showing the active download: title and progress while
 * one runs, otherwise the queued count or an idle line. Flutter pushes the
 * state through [TalosStorageBridge] ("updateQueueWidget"); this provider
 * only renders what is stored in SharedPreferences, so it also works
 * between app launches without starting the engine.
 */
class TalosQueueWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
    }

    companion object {
        const val PREFS = "talos_widget_prefs"
        const val KEY_STATUS = "status"
        const val KEY_PERCENT = "percent"
        const val KEY_ACTIVE = "active"

        fun saveAndRefresh(
            context: Context,
            status: String,
            percent: Int,
            active: Boolean,
        ) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_STATUS, status)
                .putInt(KEY_PERCENT, percent.coerceIn(0, 100))
                .putBoolean(KEY_ACTIVE, active)
                .apply()
            updateAll(context)
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TalosQueueWidgetProvider::class.java),
            )
            if (ids.isEmpty()) return
            val views = buildViews(context)
            for (id in ids) {
                manager.updateAppWidget(id, views)
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val views = RemoteViews(context.packageName, R.layout.widget_queue)
            views.setTextViewText(
                R.id.widget_status,
                prefs.getString(KEY_STATUS, "") ?: "",
            )
            views.setProgressBar(
                R.id.widget_progress,
                100,
                prefs.getInt(KEY_PERCENT, 0),
                false,
            )
            val launch = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            return views
        }
    }
}
