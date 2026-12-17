import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:uuid/uuid.dart';

import '../models/contact_item.dart';
import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/memo_item.dart';
import '../models/topic.dart';
import 'backup_service.dart';
import 'database_service.dart';

class LegacyImporter {
  LegacyImporter({required this.db});

  static const headerMagic = '79997e7ee0902e2010690e4f1951f81d';
  final DatabaseService db;
  final _uuid = const Uuid();

  static bool isLegacy(Map<String, dynamic> json) =>
      json['header'] == headerMagic && json['format'] == null;

  Future<ImportResult> importArchive(Archive archive) async {
    final jsonFile = archive.files.cast<ArchiveFile?>().firstWhere(
      (f) =>
          f?.name == 'backup.json' || f?.name.endsWith('/backup.json') == true,
      orElse: () => null,
    );
    if (jsonFile == null) {
      return const ImportResult(ok: false, warnings: ['missing_backup_json']);
    }
    final map = jsonDecode(
      utf8.decode(jsonFile.content as List<int>),
    ) as Map<String, dynamic>;
    return importJson(map);
  }

  Future<ImportResult> importZip(File file) async {
    final bytes = await file.readAsBytes();
    return importArchive(ZipDecoder().decodeBytes(bytes));
  }

  Future<ImportResult> importJson(Map<String, dynamic> map) async {
    if (!isLegacy(map)) {
      return const ImportResult(ok: false, warnings: ['not_legacy']);
    }
    final warnings = <String>[];
    var topics = 0, diaries = 0, memos = 0, contacts = 0;
    final list = map['backup_topic_list'] as List? ?? [];
    for (final raw in list) {
      final t = raw as Map<String, dynamic>;
      final topicId = (t['topic_id'] as String?) ?? _uuid.v4();
      final type = _topicType((t['topic_type'] as num?)?.toInt() ?? 1);
      final colorInt = (t['topic_color'] as num?)?.toInt() ?? 0xFF4A90E2;
      await db.upsertTopic(
        Topic(
          id: topicId,
          title: (t['topic_title'] as String?) ?? '',
          subtitle: '',
          color: _hexColor(colorInt),
          type: type,
          sortOrder: (t['topic_order'] as num?)?.toInt() ?? 0,
        ),
      );
      topics++;
      for (final e in (t['diary_topic_entries_list'] as List? ?? [])) {
        final d = e as Map<String, dynamic>;
        final id = (d['diary_entries_id'] as String?) ?? _uuid.v4();
        final ms = (d['diary_entries_time'] as num?)?.toInt() ?? 0;
        final created = DateTime.fromMillisecondsSinceEpoch(ms);
        final blocks = <DiaryBlock>[];
        for (final item in (d['diary_item_list'] as List? ?? [])) {
          final it = item as Map<String, dynamic>;
          final itype = (it['diary_item_type'] as num?)?.toInt() ?? 0;
          if (itype == 2) {
            warnings.add('skipped_web_block:$id');
            continue;
          }
          blocks.add(
            DiaryBlock(
              position: (it['diary_item_position'] as num?)?.toInt() ?? 0,
              type: itype == 1 ? BlockType.photo : BlockType.text,
              content: (it['diary_item_content'] as String?) ?? '',
            ),
          );
        }
        await db.insertDiaryEntry(
          DiaryEntry(
            id: id,
            topicId: topicId,
            createdAt: created,
            updatedAt: created,
            title: (d['diary_entries_title'] as String?) ?? '',
            mood: _mood((d['diary_entries_mood'] as num?)?.toInt() ?? 1),
            weather: Weather(
              condition: _weather(
                (d['diary_entries_weather'] as num?)?.toInt() ?? 0,
              ),
              source: WeatherSource.manual,
            ),
            location: Location(
              name: (d['diary_entries_location'] as String?) ?? '',
            ),
            blocks: blocks,
          ),
        );
        diaries++;
      }
      var memoOrder = 0;
      for (final e in (t['memo_topic_entries_list'] as List? ?? [])) {
        final m = e as Map<String, dynamic>;
        await db.insertMemo(
          MemoItem(
            id: _uuid.v4(),
            topicId: topicId,
            content: (m['memo_entries_content'] as String?) ?? '',
            isDone: (m['checked'] as bool?) ?? false,
            sortOrder: (m['memo_entries_order'] as num?)?.toInt() ?? memoOrder,
          ),
        );
        memoOrder++;
        memos++;
      }
      for (final e in (t['contacts_topic_entries_list'] as List? ?? [])) {
        final c = e as Map<String, dynamic>;
        await db.insertContact(
          ContactItem(
            id: (c['Contacts_entries_id'] as String?) ?? _uuid.v4(),
            topicId: topicId,
            name: (c['Contacts_entries_name'] as String?) ?? '',
            phone: (c['Contacts_entries_phonenumber'] as String?) ?? '',
          ),
        );
        contacts++;
      }
    }
    return ImportResult(
      topics: topics,
      diaries: diaries,
      memos: memos,
      contacts: contacts,
      warnings: warnings,
    );
  }

  static TopicType _topicType(int v) => switch (v) {
    0 => TopicType.contacts,
    2 => TopicType.memo,
    _ => TopicType.diary,
  };

  static Mood _mood(int v) => switch (v) {
    0 => Mood.happy,
    2 => Mood.unhappy,
    _ => Mood.neutral,
  };

  static WeatherCondition _weather(int v) => switch (v) {
    1 => WeatherCondition.cloudy,
    2 => WeatherCondition.windy,
    3 => WeatherCondition.rainy,
    4 => WeatherCondition.snowy,
    5 => WeatherCondition.foggy,
    _ => WeatherCondition.sunny,
  };

  static String _hexColor(int argb) {
    final hex = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${hex.toUpperCase()}';
  }
}

extension LegacyZipDetect on BackupService {
  static bool looksLegacyBytes(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final jsonFile = archive.files.cast<ArchiveFile?>().firstWhere(
        (f) => f?.name == 'backup.json',
        orElse: () => null,
      );
      if (jsonFile == null) return false;
      final map = jsonDecode(
        utf8.decode(jsonFile.content as List<int>),
      ) as Map<String, dynamic>;
      return LegacyImporter.isLegacy(map);
    } catch (_) {
      return false;
    }
  }
}
