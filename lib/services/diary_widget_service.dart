import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';

/// Clears legacy widget data and refreshes the privacy-safe Android widget.
class DiaryWidgetService {
  static const titleKey = 'widget_title';
  static const snippetKey = 'widget_snippet';
  static const moodKey = 'widget_mood';
  static const weatherKey = 'widget_weather';
  static const dateKey = 'widget_date';
  static const newEntryUri = 'mydiary://new-entry';
  static Future<void>? _pendingUpdate;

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

  Future<void> refresh() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _refreshWidget();
    }
  }

  Future<void> _refreshWidget() async {
    try {
      await const MethodChannel('mydiary/diary_widget')
          .invokeMethod<void>('refresh');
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
