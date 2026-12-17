package com.mydiary.my_diary

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import java.text.SimpleDateFormat
import android.widget.RemoteViews
import java.util.Date
import java.util.Locale

class DiaryWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        prefs.edit().apply {
            listOf("title", "snippet", "date", "mood", "weather").forEach {
                remove("flutter.widget_$it")
            }
        }.apply()
        val coral = prefs.getString("flutter.theme_id", "taki_sky") == "mitsuha_coral"
        val count = prefs.getLong("flutter.widget_count", 0L).coerceIn(0, Int.MAX_VALUE.toLong()).toInt()
        val language = prefs.getString("flutter.widget_locale", null)
        val locale = if (language == null) Locale.getDefault() else Locale.forLanguageTag(language)
        val now = Date()
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
        val savedDay = prefs.getString("flutter.widget_date_day", null)
        val weekday = if (locale.language == "vi") {
            val day = java.util.Calendar.getInstance().get(java.util.Calendar.DAY_OF_WEEK)
            if (day == java.util.Calendar.SUNDAY) "CN" else "T$day"
        } else SimpleDateFormat("EEE", locale).format(now)
        val date = if (savedDay == today) prefs.getString("flutter.widget_display_date", null)
            ?: "$weekday, ${SimpleDateFormat("d/M", locale).format(now)}"
        else "$weekday, ${SimpleDateFormat("d/M", locale).format(now)}"

        val homeIntent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val newIntent = Intent(Intent.ACTION_VIEW, Uri.parse("mydiary://new-entry"), context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val home = PendingIntent.getActivity(context, 0, homeIntent, flags)
        val newEntry = PendingIntent.getActivity(context, 1, newIntent, flags)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_diary)
            views.setInt(R.id.widget_card, "setBackgroundResource", if (coral) R.drawable.widget_background_coral else R.drawable.widget_background)
            views.setInt(R.id.widget_new_entry, "setBackgroundResource", if (coral) R.drawable.widget_action_coral else R.drawable.widget_action_background)
            views.setTextViewText(R.id.widget_date, date)
            views.setTextViewText(R.id.widget_snippet, prefs.getString("flutter.widget_count_text", null)
                ?: context.resources.getQuantityString(R.plurals.widget_entry_count, count, count))
            views.setTextViewText(R.id.widget_new_entry, prefs.getString("flutter.widget_new_entry_text", null)
                ?: context.getString(R.string.widget_new_entry))
            views.setOnClickPendingIntent(R.id.widget_card, home)
            views.setOnClickPendingIntent(R.id.widget_new_entry, newEntry)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
