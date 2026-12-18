package com.mydiary.my_diary

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.widget.RemoteViews
import java.text.SimpleDateFormat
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
        val colors = readPalette(prefs)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_diary)
            if (colors != null) {
                val density = context.resources.displayMetrics.density
                views.setImageViewBitmap(
                    R.id.widget_card_bg,
                    roundedGradient(colors.bgStart, colors.bgEnd, (220 * density).toInt(), (180 * density).toInt(), 24f * density),
                )
                views.setImageViewBitmap(
                    R.id.widget_action_bg,
                    roundedSolid(colors.actionBg, (160 * density).toInt(), (40 * density).toInt(), 24f * density),
                )
                views.setTextColor(R.id.widget_title, colors.title)
                views.setTextColor(R.id.widget_date, colors.subtitle)
                views.setTextColor(R.id.widget_snippet, colors.subtitle)
                views.setTextColor(R.id.widget_new_entry, colors.actionFg)
                views.setInt(R.id.widget_book, "setColorFilter", colors.title)
            } else {
                views.setImageViewResource(
                    R.id.widget_card_bg,
                    if (coral) R.drawable.widget_background_coral else R.drawable.widget_background,
                )
                views.setImageViewResource(
                    R.id.widget_action_bg,
                    if (coral) R.drawable.widget_action_coral else R.drawable.widget_action_background,
                )
            }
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

    private data class Palette(
        val bgStart: Int,
        val bgEnd: Int,
        val title: Int,
        val subtitle: Int,
        val actionBg: Int,
        val actionFg: Int,
    )

    private fun readPalette(prefs: android.content.SharedPreferences): Palette? {
        fun color(key: String, fallback: Int): Int {
            val value = if (prefs.contains(key)) {
                try {
                    prefs.getLong(key, fallback.toLong()).toInt()
                } catch (_: ClassCastException) {
                    prefs.getInt(key, fallback)
                }
            } else fallback
            return value
        }
        fun colorOr(newKey: String, oldKey: String, fallback: Int): Int {
            return if (prefs.contains(newKey)) color(newKey, fallback) else color(oldKey, fallback)
        }
        val hasNew = prefs.contains("flutter.widgetBgColor") && prefs.contains("flutter.widgetAccentColor")
        val hasOld = prefs.contains("flutter.widget_bg_start") && prefs.contains("flutter.widget_bg_end")
        if (!hasNew && !hasOld) return null
        val bg = colorOr("flutter.widgetBgColor", "flutter.widget_bg_start", 0)
        val accent = colorOr("flutter.widgetAccentColor", "flutter.widget_action_bg", 0)
        if (bg == 0 || accent == 0) return null
        return Palette(
            bgStart = bg,
            bgEnd = colorOr("flutter.widgetBgColor", "flutter.widget_bg_end", bg),
            title = colorOr("flutter.widgetTextColor", "flutter.widget_title_color", 0xFF183B5B.toInt()),
            subtitle = colorOr("flutter.widgetSubtextColor", "flutter.widget_subtitle_color", 0xFF183B5B.toInt()),
            actionBg = accent,
            actionFg = colorOr("flutter.widgetOnAccentColor", "flutter.widget_action_fg", 0xFFFFFFFF.toInt()),
        )
    }

    private fun roundedGradient(start: Int, end: Int, width: Int, height: Int, radius: Float): Bitmap {
        val w = width.coerceAtLeast(1)
        val h = height.coerceAtLeast(1)
        val drawable = GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(start, end))
        drawable.cornerRadius = radius
        drawable.setBounds(0, 0, w, h)
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        drawable.draw(Canvas(bitmap))
        return bitmap
    }

    private fun roundedSolid(color: Int, width: Int, height: Int, radius: Float): Bitmap {
        return roundedGradient(color, color, width, height, radius)
    }
}
