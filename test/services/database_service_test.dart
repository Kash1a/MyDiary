import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart' show DatabaseService;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService svc;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    svc = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await svc.init();
  });

  test(
    'failed block replacement rolls back diary metadata and blocks',
    () async {
      final topic = (await svc.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      final entry = DiaryEntry(
        id: 'atomic-update',
        topicId: topic.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'old',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'old block'),
        ],
      );
      await svc.insertDiaryEntry(entry);
      await svc.db.customStatement(
        "CREATE TRIGGER reject_blocks BEFORE INSERT ON diary_blocks BEGIN SELECT RAISE(ABORT, 'reject'); END",
      );
      await expectLater(
        svc.updateDiaryEntry(
          entry.copyWith(
            title: 'new',
            blocks: const [
              DiaryBlock(
                position: 0,
                type: BlockType.text,
                content: 'new block',
              ),
            ],
          ),
        ),
        throwsA(anything),
      );
      final stored = (await svc.getDiaryEntry(entry.id))!;
      expect(stored.title, 'old');
      expect(stored.blocks.single.content, 'old block');
    },
  );

  test('timeline emits updated blocks after editing an entry', () async {
    final topic = (await svc.getAllTopics()).firstWhere(
      (t) => t.type == TopicType.diary,
    );
    final entry = DiaryEntry(
      id: 'timeline-blocks',
      topicId: topic.id,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      title: 'Entry',
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: const Location(name: ''),
      blocks: const [
        DiaryBlock(position: 0, type: BlockType.text, content: 'old'),
      ],
    );
    await svc.insertDiaryEntry(entry);
    final updated = Completer<List<DiaryEntry>>();
    final subscription = svc.watchDiaryEntries(topic.id).listen((entries) {
      if (entries.isNotEmpty &&
          entries.first.blocks.any((b) => b.content == 'new') &&
          !updated.isCompleted) {
        updated.complete(entries);
      }
    });
    await svc.updateDiaryEntry(
      entry.copyWith(
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'new'),
        ],
      ),
    );
    expect(
      (await updated.future.timeout(const Duration(seconds: 2)))
          .first
          .blocks
          .first
          .content,
      'new',
    );
    await subscription.cancel();
  });

  test('insert emits timeline entry with blocks in the first snapshot', () async {
    final topic = (await svc.getAllTopics()).firstWhere(
      (t) => t.type == TopicType.diary,
    );
    final seen = Completer<DiaryEntry>();
    final subscription = svc.watchDiaryEntries(topic.id).listen((entries) {
      for (final e in entries) {
        if (e.id == 'new-atomic' && !seen.isCompleted) {
          seen.complete(e);
        }
      }
    });
    await svc.insertDiaryEntry(
      DiaryEntry(
        id: 'new-atomic',
        topicId: topic.id,
        createdAt: DateTime(2026, 3, 1),
        updatedAt: DateTime(2026, 3, 1),
        title: 'Kỷ niệm mới',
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
            content: 'Nội dung tức thì',
          ),
        ],
      ),
    );
    final stored = await seen.future.timeout(const Duration(seconds: 2));
    expect(stored.title, 'Kỷ niệm mới');
    expect(stored.blocks.single.content, 'Nội dung tức thì');
    await subscription.cancel();
  });

  test(
    'saving and updating an entry refreshes Android widget after writing data',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const channel = MethodChannel('mydiary/diary_widget');
      final titlesAtRefresh = <String?>[];
      final allRefreshed = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'refresh') {
              final prefs = await SharedPreferences.getInstance();
              titlesAtRefresh.add(prefs.getString('widget_title'));
              if (titlesAtRefresh.length == 3) allRefreshed.complete();
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final topic = (await svc.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      final entry = DiaryEntry(
        id: '',
        topicId: topic.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'First',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.cloudy,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [],
      );
      final id = await svc.insertDiaryEntry(entry);
      final saved = (await svc.getDiaryEntry(id))!;
      await svc.updateDiaryEntry(saved.copyWith(title: 'Updated'));
      final older = entry.copyWith(title: 'Older', createdAt: DateTime(2025));
      await svc.insertDiaryEntry(older);
      await allRefreshed.future.timeout(const Duration(seconds: 2));
      expect(titlesAtRefresh, [null, null, null]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('widget_count'), 2);
      await svc.deleteDiaryEntry(id);
      expect(prefs.getInt('widget_count'), 1);
    },
  );

  test(
    'saving on non-Android platforms does not call widget channel',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      var calls = 0;
      const channel = MethodChannel('mydiary/diary_widget');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async {
            calls++;
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final topic = (await svc.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      await svc.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          title: 'Saved',
          mood: Mood.neutral,
          weather: const Weather(
            condition: WeatherCondition.cloudy,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [],
        ),
      );
      expect(calls, 0);
    },
  );

  test('widget channel failure does not prevent saving', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('mydiary/diary_widget');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async {
          throw PlatformException(code: 'unavailable');
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final topic = (await svc.getAllTopics()).firstWhere(
      (t) => t.type == TopicType.diary,
    );
    final entry = DiaryEntry(
      id: '',
      topicId: topic.id,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      title: 'Saved',
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.cloudy,
        source: WeatherSource.manual,
      ),
      location: const Location(name: ''),
      blocks: const [],
    );
    final id = await svc.insertDiaryEntry(entry);
    expect((await svc.getDiaryEntry(id))?.title, 'Saved');
  });

  test('creates a diary topic on first init', () async {
    final topics = await svc.getAllTopics();
    expect(topics.single.type, TopicType.diary);
  });

  test('insert and watch diary entry with blocks', () async {
    final topics = await svc.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);

    final entry = DiaryEntry(
      id: '',
      topicId: diaryTopic.id,
      createdAt: DateTime(2026, 12, 11, 16, 21),
      updatedAt: DateTime(2026, 12, 11, 16, 21),
      title: 'Một ngày nắng đẹp',
      mood: Mood.happy,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: const Location(name: 'Hà Nội, Việt Nam'),
      blocks: const [
        DiaryBlock(
          position: 0,
          type: BlockType.text,
          content: 'Trời trong xanh.',
        ),
        DiaryBlock(position: 1, type: BlockType.photo, content: 'images/a.jpg'),
      ],
    );

    final id = await svc.insertDiaryEntry(entry);
    expect(id, isNotEmpty);

    final entries = await svc.watchDiaryEntries(diaryTopic.id).first;
    expect(entries.length, 1);
    expect(entries.first.title, 'Một ngày nắng đẹp');
    expect(entries.first.blocks.length, 2);
    expect(entries.first.hasPhoto, isTrue);
    expect(entries.first.mood, Mood.happy);
  });

  test('update entry and toggle bookmark', () async {
    final topics = await svc.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);

    final id = await svc.insertDiaryEntry(
      DiaryEntry(
        id: '',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'old',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.cloudy,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [],
      ),
    );

    await svc.setBookmarked(id, true);
    final updated = await svc.getDiaryEntry(id);
    expect(updated!.isBookmarked, isTrue);

    await svc.updateDiaryEntry(
      updated.copyWith(
        title: 'new',
        createdAt: DateTime(2025),
        updatedAt: DateTime(2027),
      ),
    );
    final again = await svc.getDiaryEntry(id);
    expect(again!.title, 'new');
    expect(again.updatedAt.year, 2027);
    expect(again.createdAt.year, 2025);
    expect(again.isBookmarked, isTrue);

    final saved = await svc.watchDiaryEntries(bookmarkedFilterId).first;
    expect(saved.map((e) => e.id), contains(id));
  });

  test('delete entry removes blocks too', () async {
    final topics = await svc.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);

    final id = await svc.insertDiaryEntry(
      DiaryEntry(
        id: '',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'to delete',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.rainy,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'x'),
        ],
      ),
    );

    await svc.deleteDiaryEntry(id);
    final gone = await svc.getDiaryEntry(id);
    expect(gone, isNull);
  });

  test('entries ordered by createdAt desc', () async {
    final topics = await svc.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);

    await svc.insertDiaryEntry(
      DiaryEntry(
        id: 'old',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        title: 'old',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.windy,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [],
      ),
    );
    await svc.insertDiaryEntry(
      DiaryEntry(
        id: 'new',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        title: 'new',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.snowy,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [],
      ),
    );

    final entries = await svc.watchDiaryEntries(diaryTopic.id).first;
    expect(entries.first.title, 'new');
    expect(entries.last.title, 'old');
  });
}
