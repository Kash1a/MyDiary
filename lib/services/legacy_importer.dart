import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:uuid/uuid.dart';

import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import 'backup_service.dart';
import 'database_service.dart';
import 'storage_service.dart';

class LegacyImporter {
  LegacyImporter({required this.db, StorageService? storage})
    : storage = storage ?? StorageService();

  static const headerMagic = '79997e7ee0902e2010690e4f1951f81d';
  final DatabaseService db;
  final StorageService storage;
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
    final images = _matchImages(archive, map);
    return commitStagedImages(
      storage: storage,
      images: images,
      run: (promote) async {
        Future<ImportResult> go() async {
          final result = await importJson(map, remapPhotos: images.keys.toSet());
          await promote();
          return result;
        }

        if (db.usesWebStore) return go();
        return db.db.transaction(go);
      },
    );
  }

  Map<String, Uint8List> _matchImages(
    Archive archive,
    Map<String, dynamic> map,
  ) {
    final refs = <String>{};
    for (final raw in (map['backup_topic_list'] as List? ?? [])) {
      if (raw is! Map<String, dynamic>) continue;
      for (final e in (raw['diary_topic_entries_list'] as List? ?? [])) {
        if (e is! Map<String, dynamic>) continue;
        for (final item in (e['diary_item_list'] as List? ?? [])) {
          if (item is! Map<String, dynamic>) continue;
          final type = (item['diary_item_type'] as num?)?.toInt() ?? 0;
          final content = (item['diary_item_content'] as String?) ?? '';
          if (type == 1 && content.isNotEmpty) refs.add(content);
        }
      }
    }
    final images = <String, Uint8List>{};
    if (refs.isEmpty) return images;
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final name = f.name.replaceAll('\\', '/');
      if (name == 'backup.json' || name.endsWith('/backup.json')) continue;
      final parts = name.split('/');
      if (parts.any((part) => part == '..' || part == '.' || part.isEmpty)) {
        continue;
      }
      final base = parts.last;
      final matched = refs.any((ref) {
        final r = ref.replaceAll('\\', '/');
        return r == name || r.endsWith('/$base') || r == base;
      });
      if (!matched) continue;
      final rel = name.contains('images/')
          ? name.substring(name.indexOf('images/'))
          : 'images/$base';
      final destParts = rel.split('/');
      if (destParts.any((part) => part == '..' || part == '.' || part.isEmpty)) {
        continue;
      }
      images[rel] = Uint8List.fromList(f.content as List<int>);
    }
    return images;
  }

  Future<ImportResult> importZip(dynamic file) async {
    final bytes = await file.readAsBytes() as List<int>;
    return importArchive(ZipDecoder().decodeBytes(bytes));
  }

  Future<ImportResult> importJson(
    Map<String, dynamic> map, {
    Set<String>? remapPhotos,
  }) async {
    if (!isLegacy(map)) {
      return const ImportResult(ok: false, warnings: ['not_legacy']);
    }
    Future<ImportResult> run() async {
      final warnings = <String>[];
      final topics = <Topic>[];
      final flags = <bool>[];
      final diaries = <DiaryEntry>[];
      final list = map['backup_topic_list'] as List? ?? [];
      for (final raw in list) {
        final t = raw as Map<String, dynamic>;
        final topicId = (t['topic_id'] as String?) ?? _uuid.v4();
        final type = _topicType((t['topic_type'] as num?)?.toInt() ?? 1);
        if (type != TopicType.diary) continue;
        final colorInt = (t['topic_color'] as num?)?.toInt() ?? 0xFF4A90E2;
        final title = (t['topic_title'] as String?) ?? '';
        topics.add(
          Topic(
            id: topicId,
            title: title,
            subtitle: '',
            color: _hexColor(colorInt),
            type: type,
            sortOrder: (t['topic_order'] as num?)?.toInt() ?? 0,
          ),
        );
        flags.add(false);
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
            var content = (it['diary_item_content'] as String?) ?? '';
            if (itype == 1 && remapPhotos != null && content.isNotEmpty) {
              content = _remapPhotoPath(content, remapPhotos);
            }
            blocks.add(
              DiaryBlock(
                position: (it['diary_item_position'] as num?)?.toInt() ?? 0,
                type: itype == 1 ? BlockType.photo : BlockType.text,
                content: content,
              ),
            );
          }
          diaries.add(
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
        }
      }
      final merged = await db.mergeImportedData(
        topics: topics,
        diaries: diaries,
        topicIsDefault: flags,
      );
      return ImportResult(
        topics: merged.topics,
        diaries: merged.diaries,
        warnings: warnings,
      );
    }

    if (db.usesWebStore) return run();
    return db.db.transaction(run);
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

  static String _remapPhotoPath(String content, Set<String> restored) {
    final n = content.replaceAll('\\', '/');
    for (final rel in restored) {
      if (rel == n || n.endsWith('/${rel.split('/').last}') || n == rel.split('/').last) {
        return rel;
      }
    }
    if (n.contains('images/')) {
      return n.substring(n.indexOf('images/'));
    }
    return n.contains('/') ? 'images/${n.split('/').last}' : 'images/$n';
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
