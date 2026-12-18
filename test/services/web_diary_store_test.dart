import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/models/user_profile.dart';
import 'package:my_diary/platform/idb_kv.dart';
import 'package:my_diary/services/backup_service.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/storage_service.dart';
import 'package:my_diary/services/web_diary_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedIdbKv implements IdbKv {
  final MemoryIdbKv inner = MemoryIdbKv();
  bool completed = false;

  @override
  Future<String?> getString(String key) => inner.getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await inner.setString(key, value);
    completed = true;
  }

  @override
  Future<void> remove(String key) => inner.remove(key);

  @override
  Future<List<String>> keys({String prefix = ''}) => inner.keys(prefix: prefix);
}

class MemoryIdbKv implements IdbKv {
  final Map<String, String> data;

  MemoryIdbKv([Map<String, String>? data]) : data = data ?? {};

  @override
  Future<String?> getString(String key) async => data[key];

  @override
  Future<void> setString(String key, String value) async => data[key] = value;

  @override
  Future<void> remove(String key) async => data.remove(key);

  @override
  Future<List<String>> keys({String prefix = ''}) async =>
      data.keys.where((k) => k.startsWith(prefix)).toList();
}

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

  test('web store cache and watch include blocks before IDB finishes', () async {
    final delayed = _DelayedIdbKv();
    final store = WebDiaryStore(kv: delayed);
    await store.load();
    delayed.completed = false;
    final topicId = store.topics.first.id;
    final seen = Completer<List<DiaryEntry>>();
    final sub = store.watchDiaryEntries(topicId).listen((entries) {
      if (entries.any((e) => e.id == 'fast-cache' && e.blocks.isNotEmpty) &&
          !seen.isCompleted) {
        seen.complete(entries);
      }
    });
    final pending = store.upsertDiary(
      _entry(id: 'fast-cache', topicId: topicId, title: 'Instant'),
    );
    expect(
      store.diaries.singleWhere((d) => d.id == 'fast-cache').blocks.single.content,
      'body',
    );
    final list = await seen.future.timeout(const Duration(seconds: 2));
    expect(list.single.blocks.single.content, 'body');
    expect(delayed.completed, isFalse);
    await pending;
    expect(delayed.completed, isTrue);
    await sub.cancel();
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

  test('auto-migrates SharedPreferences store into IdbKv', () async {
    SharedPreferences.setMockInitialValues({
      WebDiaryStore.storeKey: jsonEncode({
        'topics': [
          {
            'id': 't-legacy',
            'title': 'Legacy',
            'subtitle': '',
            'color': '#4A90E2',
            'type': 'diary',
            'sort_order': 0,
          },
        ],
        'diaries': [
          _entry(id: 'd-legacy', topicId: 't-legacy').toJson(),
        ],
        'profile': const UserProfile(
          name: 'Mitsuha',
          themeId: 'taki_sky',
          language: 'ja',
        ).toJson(),
        'search_history': ['sakura'],
      }),
    });
    final kv = MemoryIdbKv();
    final store = WebDiaryStore(kv: kv);
    await store.load();
    expect(store.topics.single.id, 't-legacy');
    expect(store.diaries.single.isBookmarked, isFalse);
    expect(store.profile.name, 'Mitsuha');
    expect(kv.data[WebDiaryStore.storeKey], isNotEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(WebDiaryStore.storeKey), isNotEmpty);
    expect(prefs.getBool(WebDiaryStore.migratedKey), isTrue);

    final reloaded = WebDiaryStore(kv: kv);
    await reloaded.load();
    expect(reloaded.diaries.single.id, 'd-legacy');
  });

  test('web backup: wipe IDB images then restore bytes', () async {
    final kv = MemoryIdbKv();
    final store = WebDiaryStore(kv: kv);
    final storage = StorageService(kv: kv, useWeb: true);
    final svc = DatabaseService(useWebStore: true, webStore: store);
    await svc.init();
    final topic = (await svc.getAllTopics()).first;
    const photoBytes = [0xFF, 0xD8, 0xFF, 7, 8, 9];
    await storage.writeImageBytes(
      'images/photo.jpg',
      Uint8List.fromList(photoBytes),
    );
    await svc.insertDiaryEntry(
      _entry(id: 'web-photo', topicId: topic.id, title: 'Pic').copyWith(
        blocks: const [
          DiaryBlock(
            position: 0,
            type: BlockType.photo,
            content: 'images/photo.jpg',
          ),
        ],
      ),
    );
    final zip = await BackupService(db: svc, storage: storage).exportBytes();
    final zipFile = ZipDecoder().decodeBytes(zip).files.firstWhere(
      (f) => f.name == 'images/photo.jpg',
    );
    expect(zipFile.content, photoBytes);

    kv.data.remove('image:images/photo.jpg');
    kv.data.remove(WebDiaryStore.storeKey);

    final kv2 = MemoryIdbKv();
    final store2 = WebDiaryStore(kv: kv2);
    final storage2 = StorageService(kv: kv2, useWeb: true);
    final svc2 = DatabaseService(useWebStore: true, webStore: store2);
    await svc2.init();
    final result = await BackupService(
      db: svc2,
      storage: storage2,
    ).importBytes(zip);
    expect(result.ok, isTrue);
    expect(
      (await svc2.getDiaryEntry('web-photo'))!.blocks.single.content,
      'images/photo.jpg',
    );
    expect(await storage2.readImageBytes('images/photo.jpg'), photoBytes);
  });

  test('web backup: additive merge keeps A and restores B', () async {
    final kv = MemoryIdbKv();
    final store = WebDiaryStore(kv: kv);
    final storage = StorageService(kv: kv, useWeb: true);
    final svc = DatabaseService(useWebStore: true, webStore: store);
    await svc.init();
    final topic = (await svc.getAllTopics()).first;
    const bytesA = [1, 1, 1];
    const bytesB = [9, 9, 9];
    await storage.writeImageBytes(
      'images/a.jpg',
      Uint8List.fromList(bytesA),
    );
    await svc.insertDiaryEntry(
      _entry(id: 'entry-a', topicId: topic.id, title: 'A').copyWith(
        blocks: const [
          DiaryBlock(
            position: 0,
            type: BlockType.photo,
            content: 'images/a.jpg',
          ),
        ],
      ),
    );
    final json = utf8.encode(
      jsonEncode({
        'format': 'mydiary-flutter',
        'topics': [
          {
            'id': 'book-b',
            'title': 'Other',
            'type': 'diary',
            'sort_order': 6,
          },
        ],
        'diaries': [
          _entry(
            id: 'entry-b',
            topicId: 'book-b',
            title: 'B',
            createdAt: DateTime(2026, 2, 1),
          ).copyWith(
            blocks: const [
              DiaryBlock(
                position: 0,
                type: BlockType.photo,
                content: 'images/b.jpg',
              ),
            ],
          ).toJson(),
        ],
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json))
      ..addFile(ArchiveFile('images/b.jpg', bytesB.length, bytesB));
    final result = await BackupService(db: svc, storage: storage).importBytes(
      Uint8List.fromList(ZipEncoder().encode(archive)),
    );
    expect(result.ok, isTrue);
    expect(await storage.readImageBytes('images/a.jpg'), bytesA);
    expect(await storage.readImageBytes('images/b.jpg'), bytesB);
    expect(
      (await svc.getDiaryEntry('entry-a'))!.blocks.single.content,
      'images/a.jpg',
    );
    expect(
      (await svc.getDiaryEntry('entry-b'))!.blocks.single.content,
      'images/b.jpg',
    );
  });
}

