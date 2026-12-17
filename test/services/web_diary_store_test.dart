import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/user_profile.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/web_diary_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

DiaryEntry _entry({
  required String id,
  required String topicId,
  String title = 'Hello',
  List<String> tags = const [],
}) {
  return DiaryEntry(
    id: id,
    topicId: topicId,
    createdAt: DateTime(2026, 1, 2),
    updatedAt: DateTime(2026, 1, 2),
    title: title,
    mood: Mood.happy,
    weather: const Weather(
      condition: WeatherCondition.sunny,
      source: WeatherSource.manual,
    ),
    location: const Location(name: 'Hanoi'),
    blocks: const [
      DiaryBlock(position: 0, type: BlockType.text, content: 'body'),
    ],
    tags: tags,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('web store CRUD topics, diaries, tags, search history persist', () async {
    final store = WebDiaryStore();
    final svc = DatabaseService(useWebStore: true, webStore: store);
    await svc.init();
    expect(svc.usesWebStore, isTrue);
    expect((await svc.getAllTopics()).length, 1);

    final topic = (await svc.getAllTopics()).first;
    await svc.upsertTopic(topic.copyWith(title: 'Renamed'));
    expect((await svc.getAllTopics()).first.title, 'Renamed');

    final id = await svc.insertDiaryEntry(
      _entry(id: 'e1', topicId: topic.id, tags: const ['a', 'b']),
    );
    expect(id, 'e1');
    expect((await svc.getDiaryEntry('e1'))?.title, 'Hello');

    await svc.updateDiaryEntry(
      _entry(id: 'e1', topicId: topic.id, title: 'Edited', tags: const ['a', 'b']),
    );
    expect((await svc.getDiaryEntry('e1'))?.title, 'Edited');

    await svc.renameTag('a', 'alpha');
    expect((await svc.getDiaryEntry('e1'))?.tags, ['alpha', 'b']);
    await svc.deleteTag('b');
    expect((await svc.getDiaryEntry('e1'))?.tags, ['alpha']);

    await svc.saveSearchHistory(const ['rain']);
    expect(await svc.getSearchHistory(), ['rain']);

    await svc.saveProfile(
      const UserProfile(name: 'Taki', themeId: 'taki_sky', language: 'en'),
    );

    final reloaded = DatabaseService(
      useWebStore: true,
      webStore: WebDiaryStore(),
    );
    await reloaded.init();
    expect((await reloaded.getAllTopics()).first.title, 'Renamed');
    expect((await reloaded.getDiaryEntry('e1'))?.title, 'Edited');
    expect((await reloaded.getProfile()).name, 'Taki');
    expect(await reloaded.getSearchHistory(), ['rain']);

    await reloaded.deleteDiaryEntry('e1');
    expect(await reloaded.getDiaryEntry('e1'), isNull);
    await reloaded.deleteDiaryTopic(topic.id);
    expect(await reloaded.getAllTopics(), isEmpty);
  });

  test('watchDiaryEntries emits after insert on web store', () async {
    final svc = DatabaseService(useWebStore: true, webStore: WebDiaryStore());
    await svc.init();
    final topic = (await svc.getAllTopics()).first;
    await svc.insertDiaryEntry(_entry(id: 'w1', topicId: topic.id));
    final list = await svc.watchDiaryEntries(topic.id).first;
    expect(list.single.id, 'w1');
  });

  test('web store persists isBookmarked across reload', () async {
    final store = WebDiaryStore();
    final svc = DatabaseService(useWebStore: true, webStore: store);
    await svc.init();
    final topic = (await svc.getAllTopics()).first;
    await svc.insertDiaryEntry(_entry(id: 'bm1', topicId: topic.id));
    await svc.setBookmarked('bm1', true);
    expect((await svc.getDiaryEntry('bm1'))!.isBookmarked, isTrue);
    final saved = await svc.watchDiaryEntries(bookmarkedFilterId).first;
    expect(saved.single.id, 'bm1');

    final reloaded = DatabaseService(
      useWebStore: true,
      webStore: WebDiaryStore(),
    );
    await reloaded.init();
    expect((await reloaded.getDiaryEntry('bm1'))!.isBookmarked, isTrue);
  });
}
