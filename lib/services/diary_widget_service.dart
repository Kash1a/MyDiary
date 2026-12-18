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
    required this.widgetAccentColor,
    required this.widgetOnAccentColor,
    required this.widgetBgColor,
    required this.widgetTextColor,
    required this.widgetSubtextColor,
  });

  final int widgetAccentColor;
  final int widgetOnAccentColor;
  final int widgetBgColor;
  final int widgetTextColor;
  final int widgetSubtextColor;

  int get bgStart => widgetBgColor;
  int get bgEnd => widgetBgColor;
  int get title => widgetTextColor;
  int get subtitle => widgetSubtextColor;
  int get actionBg => widgetAccentColor;
  int get actionFg => widgetOnAccentColor;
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
  static const accentColorKey = 'widgetAccentColor';
  static const onAccentColorKey = 'widgetOnAccentColor';
  static const bgColorKey = 'widgetBgColor';
  static const textColorKey = 'widgetTextColor';
  static const subtextColorKey = 'widgetSubtextColor';
  static const isDarkKey = 'widget_is_dark';
  static const newEntryUri = 'mydiary://new-entry';
  static Future<void>? _pendingUpdate;

  static const _onLight = Color(0xFF1A222B);
  static const _onDark = Color(0xFFFFFFFF);
  static const _darkSurface = Color(0xFF1A222B);

  static WidgetPalette paletteFrom({
    required Color accent,
    required bool isDark,
    Color? surface,
    Color? surfaceEnd,
  }) {
    final hsl = HSLColor.fromColor(accent);
    final sat = hsl.saturation;
    final Color bg;
    if (surface != null) {
      if (isDark) {
        final mix = Color.lerp(surface, surfaceEnd ?? surface, 0.5)!;
        bg = Color.lerp(_darkSurface, mix, 0.28)!;
      } else {
        bg = Color.lerp(surface, surfaceEnd ?? surface, 0.5)!;
      }
    } else if (isDark) {
      bg = hsl
          .withSaturation((sat * 0.35).clamp(0.0, 1.0))
          .withLightness(0.16)
          .toColor();
    } else {
      bg = hsl
          .withSaturation((sat * 0.42).clamp(0.0, 1.0))
          .withLightness(0.95)
          .toColor();
    }
    final onBgDark = bg.computeLuminance() > 0.5;
    final title = onBgDark
        ? hsl.withSaturation((sat * 0.55).clamp(0.0, 1.0)).withLightness(0.22).toColor()
        : _onDark;
    final subtitle = onBgDark
        ? hsl.withSaturation((sat * 0.28).clamp(0.0, 1.0)).withLightness(0.38).toColor()
        : _onDark.withValues(alpha: 0.72);
    final onAccent = accent.computeLuminance() > 0.5 ? _onLight : _onDark;
    return WidgetPalette(
      widgetAccentColor: accent.toARGB32(),
      widgetOnAccentColor: onAccent.toARGB32(),
      widgetBgColor: bg.toARGB32(),
      widgetTextColor: title.toARGB32(),
      widgetSubtextColor: subtitle.toARGB32(),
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
    Color? surface,
    Color? surfaceEnd,
  }) => _enqueue(() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final palette = paletteFrom(
        accent: accent,
        isDark: isDark,
        surface: surface,
        surfaceEnd: surfaceEnd,
      );
      await sp.setBool(isDarkKey, isDark);
      await sp.setInt(bgStartKey, palette.bgStart);
      await sp.setInt(bgEndKey, palette.bgEnd);
      await sp.setInt(titleColorKey, palette.title);
      await sp.setInt(subtitleColorKey, palette.subtitle);
      await sp.setInt(actionBgKey, palette.actionBg);
      await sp.setInt(actionFgKey, palette.actionFg);
      await sp.setInt(accentColorKey, palette.widgetAccentColor);
      await sp.setInt(onAccentColorKey, palette.widgetOnAccentColor);
      await sp.setInt(bgColorKey, palette.widgetBgColor);
      await sp.setInt(textColorKey, palette.widgetTextColor);
      await sp.setInt(subtextColorKey, palette.widgetSubtextColor);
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
    unawaited(
      const MethodChannel('mydiary/diary_widget')
          .invokeMethod<void>('refresh')
          .catchError((_) {}),
    );
  }

  static bool isNewEntryDeepLink(String? uri) {
    if (uri == null || uri.isEmpty) return false;
    final parsed = Uri.tryParse(uri);
    if (parsed == null) return false;
    return parsed.scheme == 'mydiary' && parsed.host == 'new-entry';
  }
}
