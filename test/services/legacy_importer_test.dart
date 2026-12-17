import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/services/legacy_importer.dart';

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
    expect(entry.weather.condition, WeatherCondition.rainy);
    expect(entry.blocks.single.type, BlockType.text);
    expect(await db.db.select(db.db.memos).get(), isEmpty);
    expect(await db.db.select(db.db.contacts).get(), isEmpty);
    final topics = await db.getAllTopics();
    expect(
      topics.any((t) => t.id == 't-diary' && t.type == TopicType.diary),
      isTrue,
    );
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

  test('legacy does not overwrite profile', () async {
    final before = await db.getProfile();
    await importer.importJson({
      'header': LegacyImporter.headerMagic,
      'backup_topic_list': [],
    });
    expect(await db.getProfile(), before);
  });
}
