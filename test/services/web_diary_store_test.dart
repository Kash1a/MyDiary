import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/models/user_profile.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/web_diary_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

DiaryEntry _entry({
  required String id,
  required String topicId,
  String title = 'Hello',
  List<String> tags = const [],
  DateTime? createdAt,
}) {
  final created = createdAt ?? DateTime(2026, 1, 2);
  return DiaryEntry(
    id: id,
    topicId: topicId,
    createdAt: created,
    updatedAt: created,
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

  test('web additive merge: default UUID + custom notebooks', () async {
    final svc = DatabaseService(useWebStore: true, webStore: WebDiaryStore());
    await svc.init();
    final local = (await svc.getAllTopics()).first;
    await svc.insertDiaryEntry(
      _entry(id: 'local-new', topicId: local.id, title: 'New'),
    );
    await svc.upsertTopic(
      const Topic(
        id: 'custom-keep',
        title: 'Work',
        subtitle: '',
        color: '#111111',
        type: TopicType.diary,
        sortOrder: 2,
      ),
    );
    await svc.mergeImportedData(
      topics: const [
        Topic(
          id: 'old-default',
          title: 'My Diary',
          subtitle: '',
          color: '#4A90E2',
          type: TopicType.diary,
          sortOrder: 0,
        ),
      ],
      diaries: [
        _entry(id: 'old-entry', topicId: 'old-default', title: 'Old'),
      ],
    );
    final topics = await svc.getAllTopics();
    expect(topics.any((t) => t.id == 'custom-keep'), isTrue);
    expect(topics.any((t) => t.id == 'old-default'), isFalse);
    expect((await svc.getDiaryEntry('old-entry'))!.topicId, local.id);
    expect(await svc.getDiaryEntry('local-new'), isNotNull);
  });

  test('web additive merge: same-name notebooks', () async {
    final svc = DatabaseService(useWebStore: true, webStore: WebDiaryStore());
    await svc.init();
    await svc.upsertTopic(
      const Topic(
        id: 'local-travel',
        title: 'Du lịch',
        subtitle: '',
        color: '#4A90E2',
        type: TopicType.diary,
        sortOrder: 3,
      ),
    );
    await svc.insertDiaryEntry(
      _entry(
        id: 'entry-a',
        topicId: 'local-travel',
        title: 'A',
        createdAt: DateTime(2026, 2, 1),
      ),
    );
    await svc.mergeImportedData(
      topics: const [
        Topic(
          id: 'backup-travel',
          title: 'du lịch',
          subtitle: '',
          color: '#4A90E2',
          type: TopicType.diary,
          sortOrder: 1,
        ),
      ],
      diaries: [
        _entry(
          id: 'entry-b',
          topicId: 'backup-travel',
          title: 'B',
          createdAt: DateTime(2026, 3, 1),
        ),
      ],
    );
    expect(
      (await svc.getAllTopics()).where((t) => t.id == 'backup-travel'),
      isEmpty,
    );
    expect((await svc.getDiaryEntry('entry-b'))!.topicId, 'local-travel');
  });

  test('web additive merge: skip same id overwrite', () async {
    final svc = DatabaseService(useWebStore: true, webStore: WebDiaryStore());
    await svc.init();
    final topic = (await svc.getAllTopics()).first;
    await svc.insertDiaryEntry(
      _entry(id: 'shared-x', topicId: topic.id, title: 'Edited'),
    );
    await svc.mergeImportedData(
      topics: [topic],
      diaries: [_entry(id: 'shared-x', topicId: topic.id, title: 'Old')],
    );
    expect((await svc.getDiaryEntry('shared-x'))!.title, 'Edited');
  });

  test('web additive merge: re-import is idempotent', () async {
    final svc = DatabaseService(useWebStore: true, webStore: WebDiaryStore());
    await svc.init();
    final incomingTopics = const [
      Topic(
        id: 'fresh-book',
        title: 'Fresh',
        subtitle: '',
        color: '#4A90E2',
        type: TopicType.diary,
        sortOrder: 4,
      ),
    ];
    final incomingDiaries = [_entry(id: 'fresh-d', topicId: 'fresh-book')];
    await svc.mergeImportedData(topics: incomingTopics, diaries: incomingDiaries);
    final t = (await svc.getAllTopics()).length;
    final d = (await svc.getAllDiaryEntries()).length;
    await svc.mergeImportedData(topics: incomingTopics, diaries: incomingDiaries);
    await svc.mergeImportedData(topics: incomingTopics, diaries: incomingDiaries);
    expect((await svc.getAllTopics()).length, t);
    expect((await svc.getAllDiaryEntries()).length, d);
  });

  test('web additive merge: existing image keys stay', () async {
    SharedPreferences.setMockInitialValues({
      'image:images/photo.jpg': 'AQID',
    });
    final svc = DatabaseService(useWebStore: true, webStore: WebDiaryStore());
    await svc.init();
    await svc.mergeImportedData(
      topics: const [
        Topic(
          id: 'img-book',
          title: 'Pics',
          subtitle: '',
          color: '#4A90E2',
          type: TopicType.diary,
          sortOrder: 5,
        ),
      ],
      diaries: [
        _entry(id: 'img-d', topicId: 'img-book').copyWith(
          blocks: const [
            DiaryBlock(
              position: 0,
              type: BlockType.photo,
              content: 'images/photo.jpg',
            ),
          ],
        ),
      ],
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('image:images/photo.jpg'), 'AQID');
  });
}
