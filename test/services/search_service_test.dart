import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/contact_item.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/memo_item.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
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

  test('search finds diary location, memo content, contact note', () async {
    final topics = await db.getAllTopics();
    final diary = topics.firstWhere((t) => t.type == TopicType.diary);
    final memo = topics.firstWhere((t) => t.type == TopicType.memo);
    final contacts = topics.firstWhere((t) => t.type == TopicType.contacts);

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
    await db.insertMemo(
      MemoItem(
        id: '',
        topicId: memo.id,
        content: 'Đi Hà Nội',
        isDone: false,
        sortOrder: 0,
      ),
    );
    await db.insertContact(
      ContactItem(
        id: '',
        topicId: contacts.id,
        name: 'Lan',
        phone: '1',
        note: 'Sống ở Hà Nội',
      ),
    );

    final r = await search.search('Hà Nội');
    expect(r.diaries, isNotEmpty);
    expect(r.memos, isNotEmpty);
    expect(r.contacts, isNotEmpty);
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
