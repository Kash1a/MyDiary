import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/services/diary_widget_service.dart';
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

  test('isNewEntryDeepLink matches mydiary://new-entry', () {
    expect(
      DiaryWidgetService.isNewEntryDeepLink('mydiary://new-entry'),
      isTrue,
    );
    expect(DiaryWidgetService.isNewEntryDeepLink('/'), isFalse);
    expect(DiaryWidgetService.isNewEntryDeepLink(null), isFalse);
  });
}
