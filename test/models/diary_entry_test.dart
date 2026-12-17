import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_entry.dart';

void main() {
  group('parseTagInput', () {
    test('splits comma-separated tags and trims', () {
      expect(parseTagInput('travel, food,  work'), ['travel', 'food', 'work']);
    });

    test('quoted tag with comma is a single tag', () {
      expect(parseTagInput('"hello, world", travel'), [
        'hello, world',
        'travel',
      ]);
    });

    test('empty and blank tokens are dropped', () {
      expect(parseTagInput(', , a,,'), ['a']);
      expect(parseTagInput(''), isEmpty);
    });
  });

  group('DiaryEntry tags JSON', () {
    test('round-trips tag that contains a comma', () {
      final e = DiaryEntry(
        id: 'd1',
        topicId: 't1',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
        title: 'x',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [],
        tags: const ['hello, world', 'travel'],
      );
      final back = DiaryEntry.fromJson(e.toJson());
      expect(back.tags, ['hello, world', 'travel']);
    });
  });

  group('optional weather', () {
    test('fromJson omits weather when missing or empty', () {
      final json = {
        'id': 'd1',
        'topic_id': 't1',
        'created_at': '2026-01-01T00:00:00.000Z',
        'updated_at': '2026-01-01T00:00:00.000Z',
        'title': 'x',
        'mood': 'neutral',
        'location': {'name': ''},
        'blocks': <dynamic>[],
      };
      expect(DiaryEntry.fromJson(json).weather, isNull);
      expect(
        DiaryEntry.fromJson({...json, 'weather': <String, dynamic>{}}).weather,
        isNull,
      );
    });
  });

  group('Mood expansion', () {
    test('parses 5 levels and custom', () {
      expect(moodFromName('very_happy'), Mood.veryHappy);
      expect(moodFromName('happy'), Mood.happy);
      expect(moodFromName('neutral'), Mood.neutral);
      expect(moodFromName('unhappy'), Mood.unhappy);
      expect(moodFromName('very_unhappy'), Mood.veryUnhappy);
      expect(moodFromName('custom'), Mood.custom);
      expect(moodFromName(null), isNull);
      expect(moodFromName(''), isNull);
    });

    test('fromJson leaves mood unset when missing or empty', () {
      final json = {
        'id': 'd1',
        'topic_id': 't1',
        'created_at': '2026-01-01T00:00:00.000Z',
        'updated_at': '2026-01-01T00:00:00.000Z',
        'title': 'x',
        'location': {'name': ''},
        'blocks': <dynamic>[],
      };
      expect(DiaryEntry.fromJson(json).mood, isNull);
      expect(DiaryEntry.fromJson({...json, 'mood': ''}).mood, isNull);
    });

    test('round-trips custom mood label including empty', () {
      final e = DiaryEntry(
        id: 'd1',
        topicId: 't1',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
        title: 'x',
        mood: Mood.custom,
        customMoodLabel: 'Excited!',
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [],
      );
      final back = DiaryEntry.fromJson(e.toJson());
      expect(back.mood, Mood.custom);
      expect(back.customMoodLabel, 'Excited!');

      final empty = e.copyWith(customMoodLabel: '');
      expect(DiaryEntry.fromJson(empty.toJson()).customMoodLabel, '');
    });
  });
}
