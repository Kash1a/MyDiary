import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';

class WidgetPalette {
  const WidgetPalette({
    required this.bgStart,
    required this.bgEnd,
    required this.title,
    required this.subtitle,
    required this.actionBg,
    required this.actionFg,
  });

  final int bgStart;
  final int bgEnd;
  final int title;
  final int subtitle;
  final int actionBg;
  final int actionFg;
}

/// Clears legacy widget data and refreshes the privacy-safe Android widget.
class DiaryWidgetService {
  static const titleKey = 'widget_title';
  static const snippetKey = 'widget_snippet';
  static const moodKey = 'widget_mood';
  static const weatherKey = 'widget_weather';
  static const dateKey = 'widget_date';
  static const bgStartKey = 'widget_bg_start';
  static const bgEndKey = 'widget_bg_end';
  static const titleColorKey = 'widget_title_color';
  static const subtitleColorKey = 'widget_subtitle_color';
  static const actionBgKey = 'widget_action_bg';
  static const actionFgKey = 'widget_action_fg';
  static const isDarkKey = 'widget_is_dark';
  static const newEntryUri = 'mydiary://new-entry';
  static Future<void>? _pendingUpdate;

  static WidgetPalette paletteFrom({
    required Color accent,
    required bool isDark,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: isDark ? Brightness.dark : Brightness.light,
    );
    final hsl = HSLColor.fromColor(accent);
    final Color bgStart;
    final Color bgEnd;
    final Color title;
    final Color subtitle;
    if (isDark) {
      bgStart = scheme.surfaceContainerHigh;
      bgEnd = scheme.surfaceContainerLowest;
      title = scheme.onSurface;
      subtitle = scheme.onSurfaceVariant;
    } else {
      bgStart = hsl.withSaturation(0.42).withLightness(0.95).toColor();
      bgEnd = hsl.withSaturation(0.48).withLightness(0.84).toColor();
      title = hsl.withSaturation(0.55).withLightness(0.22).toColor();
      subtitle = hsl.withSaturation(0.28).withLightness(0.38).toColor();
    }
    return WidgetPalette(
      bgStart: bgStart.toARGB32(),
      bgEnd: bgEnd.toARGB32(),
      title: title.toARGB32(),
      subtitle: subtitle.toARGB32(),
      actionBg: scheme.primary.toARGB32(),
      actionFg: scheme.onPrimary.toARGB32(),
    );
  }

  Future<void> _enqueue(Future<void> Function() update) {
    final previous = _pendingUpdate;
    final current = previous == null ? update() : previous.then((_) => update());
    _pendingUpdate = current;
    return current.whenComplete(() {
      if (identical(_pendingUpdate, current)) _pendingUpdate = null;
    });
  }

  Future<void> publishLatest(DiaryEntry entry) async {
    try {
      final sp = await SharedPreferences.getInstance().timeout(
        const Duration(milliseconds: 300),
      );
      for (final key in [titleKey, snippetKey, moodKey, weatherKey, dateKey]) {
        await sp.remove(key);
      }
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        unawaited(_refreshWidget());
      }
    } catch (_) {
      // Widget update is best-effort (no plugin channel in tests / web).
    }
  }

  Future<void> publishCount(int count, {DateTime? date}) => _enqueue(() async {
    try {
      final sp = await SharedPreferences.getInstance();
      for (final key in [titleKey, snippetKey, moodKey, weatherKey, dateKey]) {
        await sp.remove(key);
      }
      await sp.setInt('widget_count', count);
      await _publishLocalized(sp, count, date ?? DateTime.now());
    } catch (_) {
      // Widget updates must not affect diary operations.
    }
  });

  Future<void> publishLanguage(String language) => _enqueue(() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('language', language);
      await _publishLocalized(
        sp,
        sp.getInt('widget_count') ?? 0,
        DateTime.now(),
      );
    } catch (_) {
      // Widget updates must not affect settings.
    }
  });

  Future<void> _publishLocalized(
    SharedPreferences sp,
    int count,
    DateTime date,
  ) async {
    final language = sp.getString('language') ?? 'vi';
    await initializeDateFormatting(language);
    final l10n = lookupAppLocalizations(Locale(language));
    final weekday = language == 'vi'
        ? ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'][date.weekday - 1]
        : DateFormat.E(language).format(date);
    await sp.setString(
      'widget_display_date',
      '$weekday, ${date.day}/${date.month}',
    );
    await sp.setString(
      'widget_date_day',
      DateFormat('yyyy-MM-dd').format(date),
    );
    await sp.setString('widget_locale', language);
    await sp.setString('widget_count_text', l10n.widgetEntryCount(count));
    await sp.setString('widget_new_entry_text', l10n.widgetNewEntry);
    await refresh();
  }

  Future<void> publishAppearance({
    required Color accent,
    required bool isDark,
  }) => _enqueue(() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final palette = paletteFrom(accent: accent, isDark: isDark);
      await sp.setBool(isDarkKey, isDark);
      await sp.setInt(bgStartKey, palette.bgStart);
      await sp.setInt(bgEndKey, palette.bgEnd);
      await sp.setInt(titleColorKey, palette.title);
      await sp.setInt(subtitleColorKey, palette.subtitle);
      await sp.setInt(actionBgKey, palette.actionBg);
      await sp.setInt(actionFgKey, palette.actionFg);
      await refresh();
    } catch (_) {
      // Widget updates must not affect settings.
    }
  });

  Future<void> refresh() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _refreshWidget();
    }
  }

  Future<void> _refreshWidget() async {
    try {
      await const MethodChannel('mydiary/diary_widget')
          .invokeMethod<void>('refresh')
          .timeout(const Duration(milliseconds: 300));
    } catch (_) {
      // Widget refresh must not affect saving an entry.
    }
  }

  static bool isNewEntryDeepLink(String? uri) {
    if (uri == null || uri.isEmpty) return false;
    final parsed = Uri.tryParse(uri);
    if (parsed == null) return false;
    return parsed.scheme == 'mydiary' && parsed.host == 'new-entry';
  }
}
