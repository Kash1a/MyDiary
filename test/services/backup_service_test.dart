import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/models/user_profile.dart';
import 'package:my_diary/services/backup_service.dart';
import 'package:my_diary/services/database.dart'
    show AppDatabase, ContactsCompanion;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/storage_service.dart';

void main() {
  late DatabaseService db;
  late BackupService backup;
  late Directory tmp;

  setUp(() async {
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    backup = BackupService(db: db);
    tmp = await Directory.systemTemp.createTemp('md_bak');
  });

  tearDown(() async {
    db.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('backup payload keeps is_bookmarked', () async {
    final topics = await db.getAllTopics();
    final topic = topics.firstWhere((t) => t.type == TopicType.diary);
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'bm-backup',
        topicId: topic.id,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        title: 'Kept',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'x'),
        ],
        isBookmarked: true,
      ),
    );
    final payload = await backup.buildPayload();
    final diaries = payload['diaries'] as List;
    expect(
      diaries.cast<Map<String, dynamic>>().singleWhere(
        (d) => d['id'] == 'bm-backup',
      )['is_bookmarked'],
      isTrue,
    );
  });

  test('export excludes obsolete contact photos and payload keys', () async {
    final root = Directory('${tmp.path}/contacts');
    final image = File('${root.path}/images/contact.jpg');
    await image.parent.create(recursive: true);
    await image.writeAsBytes([4, 5]);
    await db.db
        .into(db.db.contacts)
        .insert(
          ContactsCompanion.insert(
            id: 'old-contact',
            topicId: 'old-topic',
            name: 'Contact',
            photo: const Value('images/contact.jpg'),
          ),
        );
    final service = BackupService(
      db: db,
      storage: StorageService(documentsDir: root),
    );
    final payload = await service.buildPayload();
    expect(payload.containsKey('memos'), isFalse);
    expect(payload.containsKey('contacts'), isFalse);
    final archive = ZipDecoder().decodeBytes(await service.exportBytes());
    expect(
      archive.files.map((f) => f.name),
      isNot(contains('images/contact.jpg')),
    );
  });

  test('image copy failure rolls back database and previous images', () async {
    final dest = Directory('${tmp.path}/copy_failure');
    final existing = File('${dest.path}/images/a.jpg');
    await existing.parent.create(recursive: true);
    await existing.writeAsBytes([1]);
    await Directory('${dest.path}/images/blocked').create();
    final importer = BackupService(
      db: db,
      storage: StorageService(documentsDir: dest),
    );
    final json = utf8.encode(
      jsonEncode({
        'format': 'mydiary-flutter',
        'topics': [
          {'id': 'rollback-image', 'title': 'Imported', 'type': 'diary'},
        ],
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json))
      ..addFile(ArchiveFile('images/a.jpg', 1, [9]))
      ..addFile(ArchiveFile('images/blocked', 1, [9]));
    await expectLater(
      importer.importBytes(Uint8List.fromList(ZipEncoder().encode(archive))),
      throwsA(anything),
    );
    expect(await existing.readAsBytes(), [1]);
    expect(
      (await db.getAllTopics()).any((t) => t.id == 'rollback-image'),
      isFalse,
    );
  });

  test('rejects image paths escaping the images directory', () async {
    final dest = Directory('${tmp.path}/app');
    final importer = BackupService(
      db: db,
      storage: StorageService(documentsDir: dest),
    );
    final json = utf8.encode(jsonEncode({'format': 'mydiary-flutter'}));
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json))
      ..addFile(ArchiveFile('images/../escaped.txt', 1, [1]));
    try {
      await importer.importBytes(
        Uint8List.fromList(ZipEncoder().encode(archive)),
      );
    } catch (_) {}
    expect(await File('${dest.path}/escaped.txt').exists(), isFalse);
  });

  test('rolls back imported topics when a later record is invalid', () async {
    final payload = {
      'format': 'mydiary-flutter',
      'topics': [
        {
          'id': 'imported',
          'title': 'Imported',
          'type': 'diary',
          'sort_order': 0,
        },
      ],
      'diaries': [42],
    };
    final json = utf8.encode(jsonEncode(payload));
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json));
    try {
      await backup.importBytes(
        Uint8List.fromList(ZipEncoder().encode(archive)),
      );
    } catch (_) {}
    expect((await db.getAllTopics()).any((t) => t.id == 'imported'), isFalse);
  });

  test('failed database import leaves existing images untouched', () async {
    final dest = Directory('${tmp.path}/app');
    final image = File('${dest.path}/images/photo.jpg');
    await image.parent.create(recursive: true);
    await image.writeAsBytes([1, 2, 3]);
    final importer = BackupService(
      db: db,
      storage: StorageService(documentsDir: dest),
    );
    final json = utf8.encode(
      jsonEncode({
        'format': 'mydiary-flutter',
        'diaries': [42],
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json))
      ..addFile(ArchiveFile('images/photo.jpg', 1, [9]));
    await expectLater(
      importer.importBytes(Uint8List.fromList(ZipEncoder().encode(archive))),
      throwsA(anything),
    );
    expect(await image.readAsBytes(), [1, 2, 3]);
  });

  test('import restores profile name and image references', () async {
    final json = utf8.encode(
      jsonEncode({
        'format': 'mydiary-flutter',
        'profile': {
          'name': 'Restored',
          'avatar': 'images/avatar.jpg',
          'banner_bg': 'images/banner.jpg',
          'theme_id': 'mitsuha_coral',
          'language': 'ja',
        },
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json));
    await backup.importBytes(Uint8List.fromList(ZipEncoder().encode(archive)));
    final profile = await db.getProfile();
    expect(profile.name, 'Restored');
    expect(profile.avatar, 'images/avatar.jpg');
    expect(profile.bannerBg, 'images/banner.jpg');
    expect(profile.themeId, 'mitsuha_coral');
    expect(profile.language, 'ja');
  });

  test('new manual weather survives JSON round trip', () {
    final condition = weatherConditionFromName('thunderstorm');
    final weather = Weather(condition: condition, source: WeatherSource.manual);
    expect(Weather.fromJson(weather.toJson()).condition, condition);
  });

  test('exported ZIP preserves UTF-8 backup.json byte length', () async {
    final topics = await db.getAllTopics();
    await db.upsertTopic(
      Topic(
        id: 'unicode',
        title: 'Nhật ký 日本語',
        subtitle: '',
        color: '#4A90E2',
        type: TopicType.diary,
        sortOrder: topics.length,
      ),
    );
    final bytes = await backup.exportBytes();
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final jsonFile = archive.files.firstWhere((f) => f.name == 'backup.json');
    expect(jsonDecode(utf8.decode(jsonFile.content as List<int>)), isA<Map>());
  });

  test(
    'round trip restores diary, photos and profile after deletion',
    () async {
      final root = Directory('${tmp.path}/roundtrip');
      final images = Directory('${root.path}/images');
      await images.create(recursive: true);
      for (final name in ['photo.jpg', 'avatar.jpg', 'banner.jpg']) {
        await File('${images.path}/$name').writeAsBytes([1, 2, 3]);
      }
      final storage = StorageService(documentsDir: root);
      final service = BackupService(db: db, storage: storage);
      final topic = (await db.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      await db.saveProfile(
        const UserProfile(
          name: 'Nhật ký',
          avatar: 'images/avatar.jpg',
          bannerBg: 'images/banner.jpg',
          themeId: 'taki_sky',
          language: 'vi',
        ),
      );
      await db.insertDiaryEntry(
        DiaryEntry(
          id: 'roundtrip',
          topicId: topic.id,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          title: 'Ngày mới',
          mood: Mood.happy,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [
            DiaryBlock(
              position: 0,
              type: BlockType.photo,
              content: 'images/photo.jpg',
            ),
          ],
        ),
      );
      final file = await service.exportZip(outputDir: tmp);
      await images.delete(recursive: true);
      final fresh = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      await fresh.init();
      final result = await BackupService(
        db: fresh,
        storage: storage,
      ).importZip(file);
      expect(result.ok, isTrue);
      expect((await fresh.getAllDiaryEntries()).single.title, 'Ngày mới');
      final profile = await fresh.getProfile();
      expect(profile.name, 'Nhật ký');
      expect(profile.avatar, 'images/avatar.jpg');
      expect(profile.bannerBg, 'images/banner.jpg');
      for (final name in ['photo.jpg', 'avatar.jpg', 'banner.jpg']) {
        expect(await File('${images.path}/$name').readAsBytes(), [1, 2, 3]);
      }
      fresh.dispose();
    },
  );

  test('export then import restores diaries', () async {
    final topics = await db.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'd1',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        title: 'Hello',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: 'HN'),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'body'),
        ],
      ),
    );
    final payload = await backup.buildPayload();
    expect(payload['format'], 'mydiary-flutter');
    expect(payload['version'], 1);
    expect(payload['exported_at'], isA<String>());
    final file = await backup.exportZip(outputDir: tmp);
    expect(await file.exists(), isTrue);
    expect(
      backup.containsSensitiveLocation(await db.getAllDiaryEntries()),
      isFalse,
    );

    final db2 = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db2.init();
    final backup2 = BackupService(db: db2);
    final result = await backup2.importZip(file);
    expect(result.ok, isTrue);
    expect(result.diaries, 1);
    final entries = await db2.getAllDiaryEntries();
    expect(entries.single.title, 'Hello');
    db2.dispose();
  });

  test('old backup memo and contact keys are ignored', () async {
    final payload = {
      'format': 'mydiary-flutter',
      'memos': [
        {
          'id': 'm1',
          'topic_id': 'topic',
          'content': 'memo',
          'is_done': false,
          'sort_order': 0,
        },
      ],
      'contacts': [
        {'id': 'c1', 'topic_id': 'topic', 'name': 'contact', 'phone': '123'},
      ],
    };
    final json = utf8.encode(jsonEncode(payload));
    final bytes = Uint8List.fromList(
      ZipEncoder().encode(
        Archive()..addFile(ArchiveFile('backup.json', json.length, json)),
      ),
    );
    expect((await backup.importBytes(bytes)).ok, isTrue);
    expect((await backup.importBytes(bytes)).ok, isTrue);
    expect(await db.db.select(db.db.memos).get(), isEmpty);
    expect(await db.db.select(db.db.contacts).get(), isEmpty);
  });

  test('encrypted export fails with wrong password', () async {
    final file = await backup.exportZip(password: 'secret', outputDir: tmp);
    final bad = await backup.importZip(file, password: 'nope');
    expect(bad.ok, isFalse);
    expect(bad.warnings, contains('wrong_password'));
    final missing = await backup.importZip(file);
    expect(missing.ok, isFalse);
    expect(missing.warnings, contains('needs_password'));
    final good = await backup.importZip(file, password: 'secret');
    expect(good.ok, isTrue);
  });

  test('corrupt zip returns invalid_zip', () async {
    final junk = File('${tmp.path}/broken.zip');
    await junk.writeAsBytes([1, 2, 3, 4, 5]);
    final result = await backup.importZip(junk);
    expect(result.ok, isFalse);
    expect(result.warnings, contains('invalid_zip'));
  });

  test('export includes images and import restores them', () async {
    final images = Directory('${tmp.path}/app/images')
      ..createSync(recursive: true);
    final img = File('${images.path}/photo.jpg');
    await img.writeAsBytes([0xFF, 0xD8, 0xFF]);
    final storage = StorageService(documentsDir: Directory('${tmp.path}/app'));
    final topics = await db.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'd-img',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        title: 'Pic',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: ''),
        blocks: const [
          DiaryBlock(
            position: 0,
            type: BlockType.photo,
            content: 'images/photo.jpg',
          ),
        ],
      ),
    );
    final exporter = BackupService(db: db, storage: storage);
    final file = await exporter.exportZip(outputDir: tmp);
    final dest = Directory('${tmp.path}/restore');
    await dest.create();
    final importer = BackupService(
      db: DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      ),
      storage: StorageService(documentsDir: dest),
    );
    await importer.db.init();
    final result = await importer.importZip(file);
    expect(result.ok, isTrue);
    expect(File('${dest.path}/images/photo.jpg').existsSync(), isTrue);
    importer.db.dispose();
  });

  DiaryEntry entryOf({
    required String id,
    required String topicId,
    required DateTime created,
    String title = 'T',
    String body = 'body',
    List<DiaryBlock>? blocks,
  }) {
    return DiaryEntry(
      id: id,
      topicId: topicId,
      createdAt: created,
      updatedAt: created,
      title: title,
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: const Location(name: ''),
      blocks: blocks ??
          [
            DiaryBlock(position: 0, type: BlockType.text, content: body),
          ],
    );
  }

  Uint8List zipPayload(Map<String, dynamic> payload, {Map<String, List<int>> images = const {}}) {
    final json = utf8.encode(jsonEncode(payload));
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', json.length, json));
    for (final e in images.entries) {
      archive.addFile(ArchiveFile(e.key, e.value.length, e.value));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  test('additive merge: old default UUID + local custom notebooks', () async {
    final localDefault = (await db.getAllTopics()).first;
    await db.insertDiaryEntry(
      entryOf(
        id: 'local-new',
        topicId: localDefault.id,
        created: DateTime(2026, 6, 1),
        title: 'New local',
        body: 'on device',
      ),
    );
    await db.upsertTopic(
      const Topic(
        id: 'custom-keep',
        title: 'Work',
        subtitle: '',
        color: '#111111',
        type: TopicType.diary,
        sortOrder: 2,
      ),
    );
    final bytes = zipPayload({
      'format': 'mydiary-flutter',
      'topics': [
        {
          'id': 'old-default-uuid',
          'title': 'My Diary',
          'type': 'diary',
          'sort_order': 0,
        },
      ],
      'diaries': [
        entryOf(
          id: 'old-entry',
          topicId: 'old-default-uuid',
          created: DateTime(2024, 1, 1),
          title: 'Old',
          body: 'from backup',
        ).toJson(),
      ],
    });
    expect((await backup.importBytes(bytes)).ok, isTrue);
    final topics = await db.getAllTopics();
    expect(topics.where((t) => t.title == 'My Diary').length, 1);
    expect(topics.any((t) => t.id == 'custom-keep'), isTrue);
    expect(topics.any((t) => t.id == 'old-default-uuid'), isFalse);
    final entries = await db.getAllDiaryEntries();
    expect(entries.map((e) => e.id).toSet(), {'local-new', 'old-entry'});
    expect(entries.every((e) => e.topicId == localDefault.id), isTrue);
  });

  test('additive merge: same notebook name different ids', () async {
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
      entryOf(
        id: 'entry-a',
        topicId: 'local-travel',
        created: DateTime(2026, 2, 1),
        title: 'A',
        body: 'local A',
      ),
    );
    final bytes = zipPayload({
      'format': 'mydiary-flutter',
      'topics': [
        {
          'id': 'backup-travel',
          'title': 'du lịch',
          'type': 'diary',
          'sort_order': 1,
        },
      ],
      'diaries': [
        entryOf(
          id: 'entry-b',
          topicId: 'backup-travel',
          created: DateTime(2026, 3, 1),
          title: 'B',
          body: 'backup B',
        ).toJson(),
      ],
    });
    expect((await backup.importBytes(bytes)).ok, isTrue);
    final travel = (await db.getAllTopics()).where(
      (t) => t.title.toLowerCase().contains('du lịch') || t.title.toLowerCase() == 'du lịch',
    );
    expect(travel.length, 1);
    expect(travel.single.id, 'local-travel');
    final inBook = (await db.getAllDiaryEntries())
        .where((e) => e.topicId == 'local-travel')
        .map((e) => e.id)
        .toSet();
    expect(inBook, {'entry-a', 'entry-b'});
  });

  test('additive merge: same id keeps local edits, no duplicate', () async {
    final topic = (await db.getAllTopics()).first;
    await db.insertDiaryEntry(
      entryOf(
        id: 'shared-x',
        topicId: topic.id,
        created: DateTime(2026, 1, 1),
        title: 'X',
        body: 'edited on device',
      ),
    );
    final bytes = zipPayload({
      'format': 'mydiary-flutter',
      'topics': [
        {
          'id': topic.id,
          'title': topic.title,
          'type': 'diary',
          'sort_order': 0,
        },
      ],
      'diaries': [
        entryOf(
          id: 'shared-x',
          topicId: topic.id,
          created: DateTime(2026, 1, 1),
          title: 'X',
          body: 'old backup body',
        ).toJson(),
      ],
    });
    await backup.importBytes(bytes);
    final matches = (await db.getAllDiaryEntries()).where((e) => e.id == 'shared-x');
    expect(matches.length, 1);
    expect(matches.single.blocks.single.content, 'edited on device');
  });

  test('additive merge: re-import same backup does not duplicate', () async {
    final bytes = zipPayload({
      'format': 'mydiary-flutter',
      'topics': [
        {'id': 'fresh-book', 'title': 'Fresh', 'type': 'diary', 'sort_order': 4},
      ],
      'diaries': [
        entryOf(
          id: 'fresh-d',
          topicId: 'fresh-book',
          created: DateTime(2025, 5, 5),
          title: 'Once',
          body: 'once',
        ).toJson(),
      ],
    });
    await backup.importBytes(bytes);
    final topics1 = (await db.getAllTopics()).length;
    final diaries1 = (await db.getAllDiaryEntries()).length;
    await backup.importBytes(bytes);
    await backup.importBytes(bytes);
    expect((await db.getAllTopics()).length, topics1);
    expect((await db.getAllDiaryEntries()).length, diaries1);
  });

  test('additive merge: existing images are not overwritten', () async {
    final dest = Directory('${tmp.path}/keep_images');
    final image = File('${dest.path}/images/photo.jpg');
    await image.parent.create(recursive: true);
    await image.writeAsBytes([1, 2, 3]);
    final importer = BackupService(
      db: db,
      storage: StorageService(documentsDir: dest),
    );
    final bytes = zipPayload(
      {
        'format': 'mydiary-flutter',
        'topics': [
          {'id': 'img-book', 'title': 'Photos', 'type': 'diary', 'sort_order': 5},
        ],
        'diaries': [
          entryOf(
            id: 'img-d',
            topicId: 'img-book',
            created: DateTime(2026, 4, 1),
            title: 'Pic',
            blocks: const [
              DiaryBlock(
                position: 0,
                type: BlockType.photo,
                content: 'images/photo.jpg',
              ),
            ],
          ).toJson(),
        ],
      },
      images: {
        'images/photo.jpg': [9, 9, 9],
      },
    );
    expect((await importer.importBytes(bytes)).ok, isTrue);
    expect(await image.readAsBytes(), [1, 2, 3]);
  });

  test('new device: wipe files then restore photo bytes from zip', () async {
    final root = Directory('${tmp.path}/device_a');
    await Directory('${root.path}/images').create(recursive: true);
    const photoBytes = [0xFF, 0xD8, 0xFF, 0xE0, 10, 20, 30];
    const avatarBytes = [0x89, 0x50, 0x4E, 0x47, 1, 2];
    await File('${root.path}/images/photo.jpg').writeAsBytes(photoBytes);
    await File('${root.path}/images/avatar.jpg').writeAsBytes(avatarBytes);
    final storage = StorageService(documentsDir: root);
    final service = BackupService(db: db, storage: storage);
    final topic = (await db.getAllTopics()).firstWhere(
      (t) => t.type == TopicType.diary,
    );
    await db.saveProfile(
      const UserProfile(
        name: 'A',
        avatar: 'images/avatar.jpg',
        themeId: 'taki_sky',
        language: 'vi',
      ),
    );
    await db.insertDiaryEntry(
      entryOf(
        id: 'with-photo',
        topicId: topic.id,
        created: DateTime(2026, 7, 1),
        title: 'Has photo',
        blocks: const [
          DiaryBlock(
            position: 0,
            type: BlockType.photo,
            content: 'images/photo.jpg',
          ),
        ],
      ),
    );
    final zipBytes = await service.exportBytes();
    final archive = ZipDecoder().decodeBytes(zipBytes);
    expect(
      archive.files.any((f) => f.name == 'images/photo.jpg'),
      isTrue,
    );
    expect(
      archive.files.firstWhere((f) => f.name == 'images/photo.jpg').content,
      photoBytes,
    );

    await Directory('${root.path}/images').delete(recursive: true);
    expect(await File('${root.path}/images/photo.jpg').exists(), isFalse);

    final dest = Directory('${tmp.path}/device_b');
    await dest.create();
    final fresh = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await fresh.init();
    final result = await BackupService(
      db: fresh,
      storage: StorageService(documentsDir: dest),
    ).importBytes(zipBytes);
    expect(result.ok, isTrue);
    final restored = (await fresh.getAllDiaryEntries()).singleWhere(
      (e) => e.id == 'with-photo',
    );
    expect(restored.blocks.single.content, 'images/photo.jpg');
    expect(
      await File('${dest.path}/images/photo.jpg').readAsBytes(),
      photoBytes,
    );
    expect(
      await File('${dest.path}/images/avatar.jpg').readAsBytes(),
      avatarBytes,
    );
    fresh.dispose();
  });

  test('additive merge keeps local photo A and restores photo B', () async {
    final dest = Directory('${tmp.path}/keep_ab');
    await Directory('${dest.path}/images').create(recursive: true);
    const bytesA = [1, 1, 1, 1];
    const bytesB = [2, 2, 2, 2];
    await File('${dest.path}/images/a.jpg').writeAsBytes(bytesA);
    final storage = StorageService(documentsDir: dest);
    final local = (await db.getAllTopics()).first;
    await db.insertDiaryEntry(
      entryOf(
        id: 'entry-a',
        topicId: local.id,
        created: DateTime(2026, 1, 1),
        title: 'A',
        blocks: const [
          DiaryBlock(
            position: 0,
            type: BlockType.photo,
            content: 'images/a.jpg',
          ),
        ],
      ),
    );
    final bytes = zipPayload(
      {
        'format': 'mydiary-flutter',
        'topics': [
          {'id': 'book-b', 'title': 'Other', 'type': 'diary', 'sort_order': 6},
        ],
        'diaries': [
          entryOf(
            id: 'entry-b',
            topicId: 'book-b',
            created: DateTime(2026, 2, 1),
            title: 'B',
            blocks: const [
              DiaryBlock(
                position: 0,
                type: BlockType.photo,
                content: 'images/b.jpg',
              ),
            ],
          ).toJson(),
        ],
      },
      images: {'images/b.jpg': bytesB},
    );
    final importer = BackupService(db: db, storage: storage);
    expect((await importer.importBytes(bytes)).ok, isTrue);
    expect(await File('${dest.path}/images/a.jpg').readAsBytes(), bytesA);
    expect(await File('${dest.path}/images/b.jpg').readAsBytes(), bytesB);
    expect(
      (await db.getDiaryEntry('entry-a'))!.blocks.single.content,
      'images/a.jpg',
    );
    expect(
      (await db.getDiaryEntry('entry-b'))!.blocks.single.content,
      'images/b.jpg',
    );
  });

  test('warns when location address or coords present', () {
    final entries = [
      DiaryEntry(
        id: 'x',
        topicId: 't',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        title: '',
        mood: Mood.neutral,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(
          name: 'HN',
          address: '1 Street',
          latitude: 21.0,
        ),
        blocks: const [],
      ),
    ];
    expect(backup.containsSensitiveLocation(entries), isTrue);
  });
}
