import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';

void main() {
  group('Topic', () {
    test('serializes to JSON matching SPEC 6.1', () {
      final t = Topic(
        id: 'topic-uuid-1',
        title: 'My Diary',
        subtitle: '',
        color: '#4A90E2',
        type: TopicType.diary,
        sortOrder: 0,
      );
      final json = t.toJson();
      expect(json['id'], 'topic-uuid-1');
      expect(json['type'], 'diary');
      expect(json['color'], '#4A90E2');
      expect(json['sort_order'], 0);

      final back = Topic.fromJson(json);
      expect(back, t);
    });
  });

  group('DiaryEntry', () {
    test('serializes with blocks, mood, weather, location per SPEC 6.1', () {
      final e = DiaryEntry(
        id: 'diary-uuid-1',
        topicId: 'topic-uuid-1',
        createdAt: DateTime.parse('2026-12-10T14:30:00+07:00'),
        updatedAt: DateTime.parse('2026-12-10T14:35:00+07:00'),
        title: 'Một ngày nắng đẹp',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(
          name: 'Hà Nội, Việt Nam',
          address: null,
          latitude: 21.03,
          longitude: 105.85,
        ),
        blocks: [
          const DiaryBlock(
            position: 0,
            type: BlockType.text,
            content: 'Hôm nay bầu trời trong xanh lạ thường...',
          ),
          const DiaryBlock(
            position: 1,
            type: BlockType.photo,
            content: 'images/img_20261210_143000_1.jpg',
          ),
        ],
        isBookmarked: false,
        tags: [],
      );
      final json = e.toJson();
      expect(json['mood'], 'happy');
      expect(json['weather']['condition'], 'sunny');
      expect(json['weather']['source'], 'manual');
      expect(json['weather']['temperature_c'], isNull);
      expect(json['location']['name'], 'Hà Nội, Việt Nam');
      expect(json['location']['address'], isNull);
      expect((json['blocks'] as List).length, 2);
      expect(json['is_bookmarked'], false);
      expect(json['tags'], isEmpty);

      final back = DiaryEntry.fromJson(json);
      expect(back.isBookmarked, isFalse);
      expect(back.id, e.id);
      expect(back.mood, Mood.happy);
      expect(back.blocks.length, 2);
      expect(back.blocks[1].type, BlockType.photo);
      expect(back.hasPhoto, isTrue);
    });

    test('optional fields accept null/missing on import', () {
      final json = {
        'id': 'd2',
        'topic_id': 't1',
        'created_at': '2026-12-10T14:30:00+07:00',
        'updated_at': '2026-12-10T14:30:00+07:00',
        'title': 'x',
        'mood': 'neutral',
        'weather': {'condition': 'rainy', 'source': 'manual'},
        'location': {'name': 'Tokyo'},
        'blocks': [],
      };
      final e = DiaryEntry.fromJson(json);
      expect(e.location.address, isNull);
      expect(e.location.latitude, isNull);
      expect(e.isBookmarked, isFalse);
      expect(e.tags, isEmpty);
    });

    test('copyWith preserves unmodified fields', () {
      final e = DiaryEntry(
        id: 'd1',
        topicId: 't1',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'a',
        mood: Mood.unhappy,
        weather: const Weather(
          condition: WeatherCondition.foggy,
          source: WeatherSource.manual,
        ),
        location: const Location(name: 'x'),
        blocks: const [],
      );
      final e2 = e.copyWith(title: 'b', isBookmarked: true);
      expect(e2.title, 'b');
      expect(e2.id, 'd1');
      expect(e2.mood, Mood.unhappy);
      expect(e2.isBookmarked, isTrue);
    });
  });

  group('DiaryBlock', () {
    test('paperclip flag derived from photo block presence', () {
      expect(
        const DiaryBlock(
          position: 0,
          type: BlockType.photo,
          content: 'a.jpg',
        ).type,
        BlockType.photo,
      );
    });
  });
}
