import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/database.dart'
    show AppDatabase, MemosCompanion;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/search_service.dart';

void main() {
  late DatabaseService db;
  late SearchService search;

  setUp(() async {
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    search = SearchService(db);
  });

  tearDown(() => db.dispose());

  test('renaming and deleting a tag updates all matching diaries', () async {
    final topic = (await db.getAllTopics()).first;
    for (final id in ['one', 'two']) {
      await db.insertDiaryEntry(DiaryEntry(
        id: id,
        topicId: topic.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: id,
        mood: Mood.happy,
        weather: const Weather(condition: WeatherCondition.sunny, source: WeatherSource.manual),
        location: const Location(name: ''),
        blocks: const [],
        tags: const ['old', 'other'],
      ));
    }
    await db.renameTag('old', 'new');
    expect((await search.search('new')).diaries.length, 2);
    await db.deleteTag('new');
    expect((await search.search('new')).diaries, isEmpty);
    expect((await db.getDiaryEntry('one'))!.tags, ['other']);
  });

  test('search finds diary location', () async {
    final topics = await db.getAllTopics();
    final diary = topics.firstWhere((t) => t.type == TopicType.diary);

    await db.insertDiaryEntry(
      DiaryEntry(
        id: '',
        topicId: diary.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'Trip',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: 'Hà Nội'),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'hello'),
        ],
      ),
    );
    final r = await search.search('Hà Nội');
    expect(r.diaries, isNotEmpty);
  });

  test('memo-only matches are treated as empty', () async {
    await db.db
        .into(db.db.memos)
        .insert(
          MemosCompanion.insert(
            id: 'old-memo',
            topicId: 'old-topic',
            content: 'unique memo text',
          ),
        );
    final result = await search.search('unique memo text');
    expect(result.isEmpty, isTrue);
  });

  test('empty query returns empty result', () async {
    final r = await search.search('   ');
    expect(r.isEmpty, isTrue);
  });

  test('search matches diary tags', () async {
    final topics = await db.getAllTopics();
    final diary = topics.firstWhere((t) => t.type == TopicType.diary);
    await db.insertDiaryEntry(
      DiaryEntry(
        id: '',
        topicId: diary.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'No match in title',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'plain'),
        ],
        tags: const ['travel'],
      ),
    );
    final r = await search.search('travel');
    expect(r.diaries, isNotEmpty);
  });

  test('filterByTags AND requires all selected tags', () async {
    final topics = await db.getAllTopics();
    final diary = topics.firstWhere((t) => t.type == TopicType.diary);
    Future<void> add(String title, List<String> tags) => db.insertDiaryEntry(
      DiaryEntry(
        id: '',
        topicId: diary.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: title,
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'x'),
        ],
        tags: tags,
      ),
    );
    await add('both', ['a', 'b']);
    await add('onlyA', ['a']);
    final all = await db.getAllDiaryEntries();
    final andHits = SearchService.filterByTags(all, ['a', 'b'], matchAll: true);
    final orHits = SearchService.filterByTags(all, ['a', 'b'], matchAll: false);
    expect(andHits.map((e) => e.title), ['both']);
    expect(orHits.map((e) => e.title).toSet(), {'both', 'onlyA'});
  });
}
