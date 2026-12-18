import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/services/diary_widget_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('vi');
    await initializeDateFormatting('ja');
  });

  test(
    'publishLatest removes old widget data and never stores entry data',
    () async {
      SharedPreferences.setMockInitialValues({
        'widget_title': 'old title',
        'widget_snippet': 'old secret',
        'widget_mood': 'happy',
        'widget_weather': 'sunny',
        'widget_date': 'old date',
      });
      final entry = DiaryEntry(
        id: '1',
        topicId: 't',
        createdAt: DateTime(2026, 3, 15, 16, 21),
        updatedAt: DateTime(2026, 3, 15, 16, 21),
        title: 'Hello',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(
            position: 0,
            type: BlockType.text,
            content: 'Snippet body',
          ),
        ],
      );
      await DiaryWidgetService().publishLatest(entry);
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString(DiaryWidgetService.titleKey), isNull);
      expect(sp.getString(DiaryWidgetService.snippetKey), isNull);
      expect(sp.getString(DiaryWidgetService.moodKey), isNull);
      expect(sp.getString(DiaryWidgetService.weatherKey), isNull);
      expect(sp.getString(DiaryWidgetService.dateKey), isNull);
    },
  );

  test(
    'publishes count including zero without retaining private fields',
    () async {
      SharedPreferences.setMockInitialValues({'widget_snippet': 'secret'});
      await DiaryWidgetService().publishCount(3);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('widget_count'), 3);
      expect(prefs.getString('widget_snippet'), isNull);
      await DiaryWidgetService().publishCount(0);
      expect(prefs.getInt('widget_count'), 0);
    },
  );

  for (final sample in [
    ('vi', 'T5, 17/12', '0 nhật ký', '2 nhật ký', '+ Viết mới'),
    ('en', 'Thu, 17/12', '0 diary entries', '2 diary entries', '+ New entry'),
    ('ja', '木, 17/12', '日記 0 件', '日記 2 件', '+ 新規作成'),
  ]) {
    test('publishes localized widget data for ${sample.$1}', () async {
      SharedPreferences.setMockInitialValues({'language': sample.$1});
      final service = DiaryWidgetService();
      await service.publishCount(0, date: DateTime(2026, 12, 17));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('widget_display_date'), sample.$2);
      expect(prefs.getString('widget_count_text'), sample.$3);
      expect(prefs.getString('widget_new_entry_text'), sample.$5);
      await service.publishCount(2, date: DateTime(2026, 12, 17));
      expect(prefs.getString('widget_count_text'), sample.$4);
    });
  }

  test(
    'changing language updates widget text without changing count',
    () async {
      SharedPreferences.setMockInitialValues({
        'language': 'en',
        'widget_count': 2,
      });
      await DiaryWidgetService().publishLanguage('vi');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('language'), 'vi');
      expect(prefs.getString('widget_count_text'), '2 nhật ký');
      expect(prefs.getString('widget_new_entry_text'), '+ Viết mới');
    },
  );

  test('concurrent updates retain latest language and count', () async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final service = DiaryWidgetService();
    await Future.wait([service.publishCount(3), service.publishLanguage('ja')]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('widget_count'), 3);
    expect(prefs.getString('widget_locale'), 'ja');
    expect(prefs.getString('widget_count_text'), '日記 3 件');
  });

  test('custom light theme publishes ARGB colors, not sky/coral fallbacks', () async {
    SharedPreferences.setMockInitialValues({});
    final theme = AppTheme();
    await theme.setCustomSeed(const Color(0xFF7C5CFF));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_id'), 'custom');
    expect(prefs.getBool('widget_is_dark'), isFalse);
    final start = prefs.getInt(DiaryWidgetService.bgStartKey)!;
    final end = prefs.getInt(DiaryWidgetService.bgEndKey)!;
    expect(start, isNot(0xFFEAF5FF));
    expect(end, isNot(0xFFC8E4FC));
    expect(start, isNot(0xFFFFF1F4));
    expect(end, isNot(0xFFF9D4DE));
    expect(prefs.getInt(DiaryWidgetService.titleColorKey), isNotNull);
    expect(prefs.getInt(DiaryWidgetService.subtitleColorKey), isNotNull);
    expect(prefs.getInt(DiaryWidgetService.actionBgKey), isNotNull);
    expect(prefs.getInt(DiaryWidgetService.actionFgKey), isNotNull);
    final palette = DiaryWidgetService.paletteFrom(
      accent: theme.accent,
      isDark: false,
    );
    expect(start, palette.bgStart);
    expect(end, palette.bgEnd);
    expect(prefs.getInt(DiaryWidgetService.actionBgKey), palette.actionBg);
  });

  test('custom dark theme publishes dark ARGB colors distinct from light sky', () async {
    SharedPreferences.setMockInitialValues({});
    final theme = AppTheme();
    await theme.setCustomSeed(const Color(0xFF2BBBAD));
    theme.toggleTheme();
    await Future<void>.delayed(Duration.zero);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('widget_is_dark'), isTrue);
    final start = prefs.getInt(DiaryWidgetService.bgStartKey)!;
    expect(start, isNot(0xFFEAF5FF));
    expect(Color(start).computeLuminance(), lessThan(0.5));
    final palette = DiaryWidgetService.paletteFrom(
      accent: theme.accent,
      isDark: true,
    );
    expect(start, palette.bgStart);
    expect(prefs.getInt(DiaryWidgetService.titleColorKey), palette.title);
    expect(prefs.getInt(DiaryWidgetService.actionFgKey), palette.actionFg);
  });

  test('palette uses exact HSL ARGB, not ColorScheme.fromSeed', () {
    const hue = 240.0;
    final vivid = HSLColor.fromAHSL(1, hue, 1.0, 0.45).toColor();
    final washed = HSLColor.fromAHSL(1, hue, 0.25, 0.45).toColor();
    final bright = HSLColor.fromAHSL(1, hue, 1.0, 0.92).toColor();
    final dark = HSLColor.fromAHSL(1, hue, 1.0, 0.18).toColor();

    final vividPalette = DiaryWidgetService.paletteFrom(
      accent: vivid,
      isDark: false,
    );
    final washedPalette = DiaryWidgetService.paletteFrom(
      accent: washed,
      isDark: false,
    );
    expect(vividPalette.widgetAccentColor, vivid.toARGB32());
    expect(washedPalette.widgetAccentColor, washed.toARGB32());
    expect(
      vividPalette.widgetAccentColor,
      isNot(washedPalette.widgetAccentColor),
    );

    final seedPrimary = ColorScheme.fromSeed(seedColor: vivid).primary;
    expect(vividPalette.widgetAccentColor, isNot(seedPrimary.toARGB32()));

    final brightPalette = DiaryWidgetService.paletteFrom(
      accent: bright,
      isDark: false,
    );
    final darkPalette = DiaryWidgetService.paletteFrom(
      accent: dark,
      isDark: false,
    );
    expect(bright.computeLuminance(), greaterThan(0.5));
    expect(dark.computeLuminance(), lessThan(0.5));
    expect(brightPalette.widgetOnAccentColor, const Color(0xFF1A222B).toARGB32());
    expect(darkPalette.widgetOnAccentColor, const Color(0xFFFFFFFF).toARGB32());
  });

  test('palette bg follows dark mode and solid pastel background', () {
    const accent = Color(0xFF00AAFF);
    final light = DiaryWidgetService.paletteFrom(accent: accent, isDark: false);
    final dark = DiaryWidgetService.paletteFrom(accent: accent, isDark: true);
    expect(Color(light.widgetBgColor).computeLuminance(), greaterThan(0.5));
    expect(Color(dark.widgetBgColor).computeLuminance(), lessThan(0.5));

    const pastel = Color(0xFFFFF2E8);
    final solid = DiaryWidgetService.paletteFrom(
      accent: accent,
      isDark: false,
      surface: pastel,
    );
    expect(solid.widgetBgColor, pastel.toARGB32());
    expect(Color(solid.widgetTextColor).computeLuminance(), lessThan(0.5));
  });

  test('publishAppearance stores five widget ARGB keys', () async {
    SharedPreferences.setMockInitialValues({});
    const accent = Color(0xFF00CC55);
    await DiaryWidgetService().publishAppearance(accent: accent, isDark: false);
    final prefs = await SharedPreferences.getInstance();
    final palette = DiaryWidgetService.paletteFrom(
      accent: accent,
      isDark: false,
    );
    expect(prefs.getInt(DiaryWidgetService.accentColorKey), palette.widgetAccentColor);
    expect(prefs.getInt(DiaryWidgetService.onAccentColorKey), palette.widgetOnAccentColor);
    expect(prefs.getInt(DiaryWidgetService.bgColorKey), palette.widgetBgColor);
    expect(prefs.getInt(DiaryWidgetService.textColorKey), palette.widgetTextColor);
    expect(prefs.getInt(DiaryWidgetService.subtextColorKey), palette.widgetSubtextColor);
  });

  test('isNewEntryDeepLink matches mydiary://new-entry', () {
    expect(
      DiaryWidgetService.isNewEntryDeepLink('mydiary://new-entry'),
      isTrue,
    );
    expect(DiaryWidgetService.isNewEntryDeepLink('/'), isFalse);
    expect(DiaryWidgetService.isNewEntryDeepLink(null), isFalse);
  });
}
