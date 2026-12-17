import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:my_diary/services/legacy_importer.dart';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/backup_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/storage_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('legacy ZIP maps diary and warns about web blocks', (
    tester,
  ) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    addTearDown(db.dispose);
    final json = jsonEncode({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [
        {
          'topic_id': 'legacy-topic',
          'topic_title': 'Legacy',
          'topic_type': 1,
          'diary_topic_entries_list': [
            {
              'diary_entries_id': 'legacy-entry',
              'diary_entries_title': 'Legacy day',
              'diary_entries_time': 1700000000000,
              'diary_entries_mood': 0,
              'diary_entries_weather': 3,
              'diary_item_list': [
                {
                  'diary_item_type': 0,
                  'diary_item_position': 0,
                  'diary_item_content': 'Legacy text',
                },
                {
                  'diary_item_type': 2,
                  'diary_item_position': 1,
                  'diary_item_content': 'ignored',
                },
              ],
            },
          ],
        },
      ],
    });
    final bytes = utf8.encode(json);
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', bytes.length, bytes));
    final result = await BackupService(db: db)
        .importBytes(Uint8List.fromList(ZipEncoder().encode(archive)));
    expect(result.ok, isTrue);
    expect(result.warnings, contains('skipped_web_block:legacy-entry'));
    final entry = await db.getDiaryEntry('legacy-entry');
    expect(entry!.title, 'Legacy day');
    expect(entry.mood, Mood.happy);
    expect(entry.weather?.condition, WeatherCondition.rainy);
    expect(entry.blocks.single.content, 'Legacy text');
  });

  testWidgets(
    'backup restores diary metadata, text and photo; encrypted backup rejects wrong password',
    (tester) async {
      final root = await Directory.systemTemp.createTemp('diary_integration_');
      final sourceDir = Directory('${root.path}/source');
      final targetDir = Directory('${root.path}/target');
      await Directory('${sourceDir.path}/images').create(recursive: true);
      await targetDir.create();
      await File('${sourceDir.path}/images/photo.jpg').writeAsBytes([1, 2, 3]);
      final previousWarningSetting =
          driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
            previousWarningSetting,
      );
      final source = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      final target = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      await source.init();
      await target.init();
      addTearDown(() async {
        source.dispose();
        target.dispose();
        await root.delete(recursive: true);
      });
      final topic = (await source.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      await source.insertDiaryEntry(
        DiaryEntry(
          id: 'entry',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          title: 'A day',
          mood: Mood.happy,
          weather: const Weather(
            condition: WeatherCondition.rainy,
            source: WeatherSource.manual,
          ),
          location: const Location(name: 'Tokyo'),
          isBookmarked: true,
          tags: const ['trip'],
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'Body'),
            DiaryBlock(
              position: 1,
              type: BlockType.photo,
              content: 'images/photo.jpg',
            ),
          ],
        ),
      );
      final exporter = BackupService(
        db: source,
        storage: StorageService(documentsDir: sourceDir),
      );
      final importer = BackupService(
        db: target,
        storage: StorageService(documentsDir: targetDir),
      );
      final plain = await exporter.exportZip(outputDir: root);
      expect((await importer.importZip(plain)).ok, isTrue);
      final entry = (await target.getAllDiaryEntries()).single;
      expect(entry.title, 'A day');
      expect(entry.mood, Mood.happy);
      expect(entry.weather?.condition, WeatherCondition.rainy);
      expect(entry.location.name, 'Tokyo');
      expect(entry.isBookmarked, isTrue);
      expect(entry.tags, ['trip']);
      expect(entry.blocks.first.content, 'Body');
      expect(await File('${targetDir.path}/images/photo.jpg').readAsBytes(), [
        1,
        2,
        3,
      ]);
      final encrypted = await exporter.exportZip(
        outputDir: root,
        password: 'secret',
      );
      expect(
        (await importer.importZip(encrypted, password: 'wrong')).ok,
        isFalse,
      );
      expect(
        (await importer.importZip(encrypted, password: 'secret')).ok,
        isTrue,
      );
    },
  );
}
