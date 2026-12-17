import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/backup_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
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
  });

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

  test('reimport replaces memo and contact with duplicate IDs', () async {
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
    expect(
      (await db.getAllMemos()).where((m) => m.id == 'm1').single.content,
      'memo',
    );
    expect(
      (await db.getAllContacts()).where((c) => c.id == 'c1').single.name,
      'contact',
    );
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
