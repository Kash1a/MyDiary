import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/backup_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/storage_service.dart';
import 'package:my_diary/platform/web_share.dart';
import 'package:my_diary/services/web_file_service.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import 'dart:io';

void main() {
  test('pickImportFile returns injected bytes', () async {
    final svc = WebFileService(
      picker: () async =>
          PickedBackupFile(name: 'a.zip', bytes: Uint8List.fromList([1, 2])),
    );
    final picked = await svc.pickImportFile();
    expect(picked?.name, 'a.zip');
    expect(picked?.bytes, [1, 2]);
  });

  test('pickImportFile returns null when cancelled', () async {
    final svc = WebFileService(picker: () async => null);
    expect(await svc.pickImportFile(), isNull);
  });

  test('saveExportFile falls back to download when share is unsupported', () async {
    expect(await shareBackupFile(Uint8List.fromList([1]), 'a.zip'), isFalse);
  });

  test('saveExportFile invokes saver with suggested name', () async {
    Uint8List? saved;
    String? name;
    final svc = WebFileService(
      saver: (bytes, suggested) async {
        saved = bytes;
        name = suggested;
      },
    );
    await svc.saveExportFile(Uint8List.fromList([9, 8]), 'MyDiaryBackup.zip');
    expect(saved, [9, 8]);
    expect(name, 'MyDiaryBackup.zip');
  });

  test('backup bytes export/import roundtrip via WebFileService', () async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    final topics = await db.getAllTopics();
    final diaryTopic = topics.firstWhere((t) => t.type == TopicType.diary);
    await db.insertDiaryEntry(
      DiaryEntry(
        id: 'web1',
        topicId: diaryTopic.id,
        createdAt: DateTime(2026, 2, 1),
        updatedAt: DateTime(2026, 2, 1),
        title: 'Web',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: 'WebCity'),
        blocks: const [
          DiaryBlock(position: 0, type: BlockType.text, content: 'hi'),
        ],
      ),
    );
    final backup = BackupService(db: db);
    final bytes = await backup.exportBytes();
    Uint8List? downloaded;
    final files = WebFileService(
      saver: (b, _) async => downloaded = b,
      picker: () async => PickedBackupFile(name: 'b.zip', bytes: downloaded!),
    );
    await files.saveExportFile(bytes, 'MyDiaryBackup.zip');

    final db2 = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db2.init();
    final picked = await files.pickImportFile();
    final result = await BackupService(db: db2).importBytes(picked!.bytes);
    expect(result.ok, isTrue);
    expect((await db2.getAllDiaryEntries()).single.title, 'Web');
    db.dispose();
    db2.dispose();
  });

  test('StorageService.saveImageBytes stores under images/', () async {
    final tmp = await Directory.systemTemp.createTemp('md_web_img');
    final svc = StorageService(documentsDir: tmp);
    final rel = await svc.saveImageBytes(Uint8List.fromList([4, 5, 6]), '.png');
    expect(rel.startsWith('images/'), isTrue);
    expect(p.extension(rel), '.png');
    expect(await (await svc.getImageFile(rel)).readAsBytes(), [4, 5, 6]);
    await tmp.delete(recursive: true);
  });
}
