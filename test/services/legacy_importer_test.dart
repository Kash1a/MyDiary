import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/legacy_importer.dart';
import 'package:my_diary/services/storage_service.dart';

void main() {
  late DatabaseService db;
  late LegacyImporter importer;

  setUp(() async {
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    importer = LegacyImporter(db: db);
  });

  tearDown(() => db.dispose());

  test('rolls back all legacy writes on invalid later topic', () async {
    await expectLater(
      importer.importJson({
        'header': LegacyImporter.headerMagic,
        'backup_topic_list': [
          {'topic_id': 'rollback-legacy', 'topic_title': 'First'},
          42,
        ],
      }),
      throwsA(anything),
    );
    expect(
      (await db.getAllTopics()).any((t) => t.id == 'rollback-legacy'),
      isFalse,
    );
  });

  test('detects legacy header', () {
    expect(
      LegacyImporter.isLegacy({'header': LegacyImporter.headerMagic}),
      isTrue,
    );
    expect(LegacyImporter.isLegacy({'format': 'mydiary.v1'}), isFalse);
  });

  test('imports diaries and skips legacy memo and contact data', () async {
    final result = await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': 't-diary',
          'topic_title': 'My Diary',
          'topic_type': 1,
          'topic_color': 0xFF4A90E2,
          'topic_order': 0,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'd1',
              'diary_entries_title': 'Day',
              'diary_entries_time': 1700000000000,
              'diary_entries_mood': 0,
              'diary_entries_weather': 3,
              'diary_entries_location': 'Tokyo',
              'diary_item_list': [
                {
                  'diary_item_type': 0,
                  'diary_item_position': 0,
                  'diary_item_content': 'hello',
                },
                {
                  'diary_item_type': 2,
                  'diary_item_position': 1,
                  'diary_item_content': 'http://x',
                },
              ],
            },
          ],
        },
        {
          'topic_id': 't-memo',
          'topic_title': 'Memo',
          'topic_type': 2,
          'topic_order': 1,
          'memo_topic_entries_list': [
            {
              'memo_entries_content': 'buy milk',
              'memo_entries_order': 0,
              'checked': true,
            },
          ],
        },
        {
          'topic_id': 't-con',
          'topic_title': 'Contacts',
          'topic_type': 0,
          'topic_order': 2,
          'contacts_topic_entries_list': [
            {
              'Contacts_entries_id': 'c1',
              'Contacts_entries_name': 'Ada',
              'Contacts_entries_phonenumber': '123',
            },
          ],
        },
      ],
    });
    expect(result.ok, isTrue);
    expect(result.diaries, 1);
    expect(result.warnings, contains('skipped_web_block:d1'));
    final entry = await db.getDiaryEntry('d1');
    expect(entry!.mood, Mood.happy);
    expect(entry.weather?.condition, WeatherCondition.rainy);
    expect(entry.blocks.single.type, BlockType.text);
    expect(await db.db.select(db.db.memos).get(), isEmpty);
    expect(await db.db.select(db.db.contacts).get(), isEmpty);
    final topics = await db.getAllTopics();
    expect(topics.where((t) => t.type == TopicType.diary).length, 1);
    expect((await db.getDiaryEntry('d1'))!.topicId, topics.first.id);
  });

  test('legacy missing optional fields still imports', () async {
    final result = await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': 'bare',
          'topic_type': 1,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'd-bare',
              'diary_item_list': [
                {'diary_item_type': 0, 'diary_item_content': 'x'},
              ],
            },
          ],
        },
      ],
    });
    expect(result.ok, isTrue);
    expect(result.diaries, 1);
    final entry = await db.getDiaryEntry('d-bare');
    expect(entry!.title, '');
    expect(entry.mood, Mood.neutral);
  });

  test('legacy zip restores matched photos without crashing when none exist',
      () async {
    final tmp = await Directory.systemTemp.createTemp('md_legacy');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
    final storage = StorageService(documentsDir: tmp);
    final withPhotos = LegacyImporter(db: db, storage: storage);
    final json = utf8.encode(
      jsonEncode({
        'header': LegacyImporter.headerMagic,
        'backup_topic_list': [
          {
            'topic_id': 't-photo',
            'topic_title': 'Diary',
            'topic_type': 1,
            'diary_topic_entries_list': [
              {
                'diary_entries_id': 'd-photo',
                'diary_item_list': [
                  {
                    'diary_item_type': 1,
                    'diary_item_position': 0,
                    'diary_item_content': '/sdcard/MyDiary/photo.jpg',
                  },
                ],
              },
            ],
          },
        ],
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json))
      ..addFile(ArchiveFile('photo.jpg', 3, [1, 2, 3]));
    final result = await withPhotos.importArchive(archive);
    expect(result.ok, isTrue);
    final entry = await db.getDiaryEntry('d-photo');
    expect(entry!.blocks.single.content, 'images/photo.jpg');
    expect(await File('${tmp.path}/images/photo.jpg').readAsBytes(), [1, 2, 3]);

    final emptyJson = utf8.encode(
      jsonEncode({
        'header': LegacyImporter.headerMagic,
        'backup_topic_list': [
          {
            'topic_id': 't-empty',
            'topic_type': 1,
            'diary_topic_entries_list': [
              {
                'diary_entries_id': 'd-empty',
                'diary_item_list': [
                  {'diary_item_type': 0, 'diary_item_content': 'hi'},
                ],
              },
            ],
          },
        ],
      }),
    );
    final empty = Archive()
      ..addFile(ArchiveFile('backup.json', emptyJson.length, emptyJson));
    expect((await withPhotos.importArchive(empty)).ok, isTrue);
    expect((await db.getDiaryEntry('d-empty'))!.blocks.single.content, 'hi');
  });

  test('legacy additive: default notebook remapped, custom kept', () async {
    final local = (await db.getAllTopics()).first;
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'local-new',
        topicId: local.id,
        createdAt: DateTime(2026, 6, 1),
        updatedAt: DateTime(2026, 6, 1),
        title: 'New',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'device'),
        ],
      ),
    );
    await db.upsertTopic(
      const Topic(
        id: 'keep-me',
        title: 'Custom',
        subtitle: '',
        color: '#000000',
        type: TopicType.diary,
        sortOrder: 2,
      ),
    );
    await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': 'legacy-default',
          'topic_title': 'My Diary',
          'topic_type': 1,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'legacy-old',
              'diary_entries_title': 'Old',
              'diary_entries_time': 1700000000000,
              'diary_item_list': [
                {'diary_item_type': 0, 'diary_item_content': 'legacy'},
              ],
            },
          ],
        },
      ],
    });
    final topics = await db.getAllTopics();
    expect(topics.any((t) => t.id == 'keep-me'), isTrue);
    expect(topics.any((t) => t.id == 'legacy-default'), isFalse);
    expect((await db.getDiaryEntry('legacy-old'))!.topicId, local.id);
    expect(await db.getDiaryEntry('local-new'), isNotNull);
  });

  test('legacy additive: same-name notebooks merge', () async {
    await db.upsertTopic(
      const Topic(
        id: 'local-travel',
        title: 'Du lịch',
        subtitle: '',
        color: '#4A90E2',
        type: TopicType.diary,
        sortOrder: 3,
      ),
    );
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'entry-a',
        topicId: 'local-travel',
        createdAt: DateTime(2026, 2, 1),
        updatedAt: DateTime(2026, 2, 1),
        title: 'A',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'A'),
        ],
      ),
    );
    await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': 'legacy-travel',
          'topic_title': 'du lịch',
          'topic_type': 1,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'entry-b',
              'diary_entries_title': 'B',
              'diary_entries_time': 1710000000000,
              'diary_item_list': [
                {'diary_item_type': 0, 'diary_item_content': 'B'},
              ],
            },
          ],
        },
      ],
    });
    expect(
      (await db.getAllTopics()).where((t) => t.id == 'legacy-travel'),
      isEmpty,
    );
    expect((await db.getDiaryEntry('entry-b'))!.topicId, 'local-travel');
  });

  test('legacy additive: same id keeps local content', () async {
    final topic = (await db.getAllTopics()).first;
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'shared-x',
        topicId: topic.id,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        title: 'X',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'new'),
        ],
      ),
    );
    await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': topic.id,
          'topic_title': topic.title,
          'topic_type': 1,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'shared-x',
              'diary_entries_title': 'X',
              'diary_entries_time': DateTime(2026, 1, 1).millisecondsSinceEpoch,
              'diary_item_list': [
                {'diary_item_type': 0, 'diary_item_content': 'old'},
              ],
            },
          ],
        },
      ],
    });
    expect((await db.getDiaryEntry('shared-x'))!.blocks.single.content, 'new');
    expect((await db.getAllDiaryEntries()).where((e) => e.id == 'shared-x').length, 1);
  });

  test('legacy additive: re-import is idempotent', () async {
    final payload = {
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': 'once-book',
          'topic_title': 'Once',
          'topic_type': 1,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'once-d',
              'diary_entries_title': 'Once',
              'diary_entries_time': 1720000000000,
              'diary_item_list': [
                {'diary_item_type': 0, 'diary_item_content': 'x'},
              ],
            },
          ],
        },
      ],
    };
    await importer.importJson(payload);
    final t = (await db.getAllTopics()).length;
    final d = (await db.getAllDiaryEntries()).length;
    await importer.importJson(payload);
    await importer.importJson(payload);
    expect((await db.getAllTopics()).length, t);
    expect((await db.getAllDiaryEntries()).length, d);
  });

  test('legacy zip keeps existing photos', () async {
    final tmp = await Directory.systemTemp.createTemp('md_legacy_keep');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
    final existing = File('${tmp.path}/images/photo.jpg');
    await existing.parent.create(recursive: true);
    await existing.writeAsBytes([1, 2, 3]);
    final withPhotos = LegacyImporter(
      db: db,
      storage: StorageService(documentsDir: tmp),
    );
    final json = utf8.encode(
      jsonEncode({
        'header': LegacyImporter.headerMagic,
        'backup_topic_list': [
          {
            'topic_id': 't-photo2',
            'topic_title': 'Pics',
            'topic_type': 1,
            'diary_topic_entries_list': [
              {
                'diary_entries_id': 'd-photo2',
                'diary_item_list': [
                  {
                    'diary_item_type': 1,
                    'diary_item_position': 0,
                    'diary_item_content': 'images/photo.jpg',
                  },
                ],
              },
            ],
          },
        ],
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json))
      ..addFile(ArchiveFile('images/photo.jpg', 3, [9, 9, 9]));
    expect((await withPhotos.importArchive(archive)).ok, isTrue);
    expect(await existing.readAsBytes(), [1, 2, 3]);
  });

  test('legacy does not overwrite profile', () async {
    final before = await db.getProfile();
    await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [],
    });
    expect(await db.getProfile(), before);
  });
}
