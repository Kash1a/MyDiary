import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../models/user_profile.dart';

import 'backup_merge.dart';
import 'database.dart' as db_drift;
import 'diary_widget_service.dart';
import 'web_diary_store.dart';

// ---------------------------------------------------------------------------
// Database Service (high-level operations)
// ---------------------------------------------------------------------------

/// High-level service exposing DAO-style operations and seeding a diary topic.
class DatabaseService extends ChangeNotifier {
  final db_drift.AppDatabase? sqlite;
  final WebDiaryStore? _web;
  final Uuid _uuid = const Uuid();

  db_drift.AppDatabase get db {
    final s = sqlite;
    if (s == null) {
      throw StateError('SQLite is not used on web');
    }
    return s;
  }

  bool get usesWebStore => _web != null;

  DatabaseService({
    db_drift.AppDatabase? database,
    WebDiaryStore? webStore,
    bool? useWebStore,
  }) : _web =
           webStore ??
           ((useWebStore ?? (kIsWeb && database == null))
               ? WebDiaryStore()
               : null),
       sqlite =
           database ??
           ((useWebStore ?? (kIsWeb && database == null))
               ? null
               : db_drift.AppDatabase());

  Future<void> init() async {
    final web = _web;
    if (web != null) {
      await web.load();
      await _publishWidgetCount();
      return;
    }
    final count = await db.topics.select().get();
    if (count.isEmpty) {
      await _insertDefaultTopics();
    }
    await _publishWidgetCount();
  }

  Future<void> _insertDefaultTopics() async {
    await db.batch((batch) {
      batch.insertAll(db.topics, [
        db_drift.TopicsCompanion.insert(
          id: _uuid.v4(),
          title: 'My Diary',
          type: 'diary',
          sortOrder: const drift.Value(0),
        ),
      ]);
    });
    notifyListeners();
  }

  Future<void> wipeAll() async {
    final web = _web;
    if (web != null) {
      await web.wipeAll();
      notifyListeners();
      return;
    }
    await db.transaction(() async {
      await db.delete(db.diaryBlocks).go();
      await db.delete(db.diaries).go();
      await db.delete(db.memos).go();
      await db.delete(db.contacts).go();
      await db.delete(db.userProfileTable).go();
      await db.delete(db.topics).go();
    });
    await _insertDefaultTopics();
  }

  // --- Topics --------------------------------------------------------------

  Stream<List<Topic>> watchTopics() {
    final web = _web;
    if (web != null) return web.watchTopics();
    final query = db.select(db.topics)
      ..orderBy([(t) => drift.OrderingTerm.asc(t.sortOrder)]);
    return query.watch().map((rows) => rows.map(_rowToTopic).toList());
  }

  Future<List<Topic>> getAllTopics() async {
    final web = _web;
    if (web != null) {
      final list = List<Topic>.from(web.topics)
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    }
    final rows = await (db.select(
      db.topics,
    )..orderBy([(t) => drift.OrderingTerm.asc(t.sortOrder)])).get();
    return rows.map(_rowToTopic).toList();
  }

  Future<Topic?> defaultDiaryTopic() async {
    return BackupMerge.currentDefault(await getAllTopics());
  }

  Future<bool> insertTopicIfAbsent(Topic topic) async {
    final existing = await getAllTopics();
    if (existing.any((t) => t.id == topic.id)) return false;
    await upsertTopic(topic);
    return true;
  }

  Future<bool> insertDiaryIfAbsent(DiaryEntry entry) async {
    final existing = await getAllDiaryEntries();
    if (BackupMerge.shouldSkipEntry(entry, existing)) return false;
    await insertDiaryEntry(entry);
    return true;
  }

  Future<ImportResult> mergeImportedData({
    required List<Topic> topics,
    required List<DiaryEntry> diaries,
    List<bool>? topicIsDefault,
    UserProfile? profile,
  }) async {
    var topicCount = 0;
    var diaryCount = 0;
    if (profile != null) {
      await saveProfile(profile);
    }
    final existingTopics = await getAllTopics();
    final remap = BackupMerge.topicIdRemap(
      existing: existingTopics,
      incoming: topics,
      incomingIsDefault: topicIsDefault,
    );
    final existingIds = {for (final t in existingTopics) t.id};
    for (final topic in topics) {
      if (topic.type != TopicType.diary) continue;
      final target = remap[topic.id] ?? topic.id;
      if (existingIds.contains(target)) continue;
      if (await insertTopicIfAbsent(topic)) {
        existingIds.add(topic.id);
        topicCount++;
      }
    }
    final defaultId =
        (await defaultDiaryTopic())?.id ??
        (existingIds.isEmpty ? '' : existingIds.first);
    final existingDiaries = await getAllDiaryEntries();
    for (final raw in diaries) {
      var topicId = remap[raw.topicId] ?? raw.topicId;
      if (topicId.isEmpty || !existingIds.contains(topicId)) {
        topicId = defaultId;
      }
      final entry = raw.copyWith(topicId: topicId);
      if (BackupMerge.shouldSkipEntry(entry, existingDiaries)) continue;
      if (await insertDiaryIfAbsent(entry)) {
        existingDiaries.add(entry);
        diaryCount++;
      }
    }
    return ImportResult(topics: topicCount, diaries: diaryCount);
  }

  Future<void> upsertTopic(Topic topic) async {
    final web = _web;
    if (web != null) {
      await web.upsertTopic(topic);
      notifyListeners();
      return;
    }
    await db
        .into(db.topics)
        .insertOnConflictUpdate(
          db_drift.TopicsCompanion.insert(
            id: topic.id,
            title: topic.title,
            subtitle: drift.Value(topic.subtitle),
            color: drift.Value(topic.color),
            type: topic.type.name,
            sortOrder: drift.Value(topic.sortOrder),
          ),
        );
    notifyListeners();
  }

  Future<void> deleteDiaryTopic(String id) async {
    final web = _web;
    if (web != null) {
      await web.deleteTopic(id);
      await _publishWidgetCount();
      notifyListeners();
      return;
    }
    await db.transaction(() async {
      final entries = await (db.select(db.diaries)
            ..where((d) => d.topicId.equals(id)))
          .get();
      for (final entry in entries) {
        await (db.delete(db.diaryBlocks)
              ..where((b) => b.diaryId.equals(entry.id)))
            .go();
      }
      await (db.delete(db.diaries)..where((d) => d.topicId.equals(id))).go();
      await (db.delete(db.topics)..where((t) => t.id.equals(id))).go();
    });
    await _publishWidgetCount();
    notifyListeners();
  }

  Topic _rowToTopic(db_drift.Topic row) => Topic(
    id: row.id,
    title: row.title,
    subtitle: row.subtitle,
    color: row.color,
    type: topicTypeFromName(row.type),
    sortOrder: row.sortOrder,
  );

  // --- Diaries -------------------------------------------------------------

  /// Entries of one topic, newest first.
  Stream<List<DiaryEntry>> watchDiaryEntries(String topicId) {
    final web = _web;
    if (web != null) return web.watchDiaryEntries(topicId);
    final query = topicId == bookmarkedFilterId
        ? (db.select(db.diaries)
              ..where((d) => d.isBookmarked.equals(true))
              ..orderBy([
                (d) => drift.OrderingTerm.desc(d.createdAt),
                (d) => drift.OrderingTerm.desc(d.id),
              ]))
              .watch()
        : (db.select(db.diaries)
              ..where((d) => d.topicId.equals(topicId))
              ..orderBy([
                (d) => drift.OrderingTerm.desc(d.createdAt),
                (d) => drift.OrderingTerm.desc(d.id),
              ]))
              .watch();
    return query.asyncMap((rows) async {
      final entries = <DiaryEntry>[];
      for (final row in rows) {
        entries.add(await _rowToDiaryEntry(row));
      }
      return entries;
    });
  }

  Future<DiaryEntry?> getDiaryEntry(String id) async {
    final web = _web;
    if (web != null) {
      for (final e in web.diaries) {
        if (e.id == id) return e;
      }
      return null;
    }
    final row = await (db.select(
      db.diaries,
    )..where((d) => d.id.equals(id))).getSingleOrNull();
    return row == null ? null : _rowToDiaryEntry(row);
  }

  Future<DiaryEntry> _rowToDiaryEntry(db_drift.Diary row) async {
    final blockRows =
        await (db.select(db.diaryBlocks)
              ..where((b) => b.diaryId.equals(row.id))
              ..orderBy([(b) => drift.OrderingTerm.asc(b.position)]))
            .get();
    final tagList = _decodeTags(row.tags);

    return DiaryEntry(
      id: row.id,
      topicId: row.topicId,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      title: row.title,
      mood: moodFromName(row.mood.isEmpty ? null : row.mood),
      customMoodLabel: row.customMoodLabel,
      weather: row.weatherCondition.isEmpty
          ? null
          : Weather(
              condition: weatherConditionFromName(row.weatherCondition),
              temperatureC: row.weatherTempC,
              source: weatherSourceFromName(row.weatherSource),
            ),
      location: Location(
        name: row.locationName,
        address: row.locationAddress,
        latitude: row.latitude,
        longitude: row.longitude,
      ),
      blocks: blockRows
          .map<DiaryBlock>(
            (b) => DiaryBlock(
              position: b.position,
              type: blockTypeFromName(b.type),
              content: b.content,
            ),
          )
          .toList(),
      isBookmarked: row.isBookmarked,
      tags: tagList,
    );
  }

  Future<String> insertDiaryEntry(DiaryEntry entry) async {
    final web = _web;
    if (web != null) {
      final id = await web.upsertDiary(entry);
      await _publishWidgetCount();
      notifyListeners();
      return id;
    }
    final id = entry.id.isEmpty ? _uuid.v4() : entry.id;
    await db.transaction(() async {
      await db
          .into(db.diaries)
          .insert(
            db_drift.DiariesCompanion.insert(
              id: id,
              topicId: entry.topicId,
              createdAt: entry.createdAt,
              updatedAt: entry.updatedAt,
              title: drift.Value(entry.title),
              mood: drift.Value(moodToName(entry.mood)),
              customMoodLabel: drift.Value(entry.customMoodLabel),
              weatherCondition: drift.Value(entry.weather?.condition.name ?? ''),
              weatherTempC: drift.Value(entry.weather?.temperatureC),
              weatherSource: drift.Value(entry.weather?.source.name ?? 'manual'),
              locationName: drift.Value(entry.location.name),
              locationAddress: drift.Value(entry.location.address),
              latitude: drift.Value(entry.location.latitude),
              longitude: drift.Value(entry.location.longitude),
              isBookmarked: drift.Value(entry.isBookmarked),
              tags: drift.Value(_encodeTags(entry.tags)),
            ),
          );
      await _replaceBlocks(id, entry.blocks);
    });
    await _publishWidgetCount();
    notifyListeners();
    return id;
  }

  Future<void> updateDiaryEntry(DiaryEntry entry) async {
    final web = _web;
    if (web != null) {
      await web.upsertDiary(entry);
      await _publishWidgetCount();
      notifyListeners();
      return;
    }
    await db.transaction(() async {
      await (db.update(db.diaries)..where((d) => d.id.equals(entry.id))).write(
        db_drift.DiariesCompanion(
          createdAt: drift.Value(entry.createdAt),
          updatedAt: drift.Value(entry.updatedAt),
          title: drift.Value(entry.title),
          mood: drift.Value(moodToName(entry.mood)),
          customMoodLabel: drift.Value(entry.customMoodLabel),
          weatherCondition: drift.Value(entry.weather?.condition.name ?? ''),
          weatherTempC: drift.Value(entry.weather?.temperatureC),
          weatherSource: drift.Value(entry.weather?.source.name ?? 'manual'),
          locationName: drift.Value(entry.location.name),
          locationAddress: drift.Value(entry.location.address),
          latitude: drift.Value(entry.location.latitude),
          longitude: drift.Value(entry.location.longitude),
          isBookmarked: drift.Value(entry.isBookmarked),
          tags: drift.Value(_encodeTags(entry.tags)),
        ),
      );
      await _replaceBlocks(entry.id, entry.blocks);
    });
    await _publishWidgetCount();
    notifyListeners();
  }

  Future<void> _publishWidgetCount() async {
    final web = _web;
    if (web != null) {
      await DiaryWidgetService().publishCount(web.diaries.length);
      return;
    }
    final count = db.diaries.id.count();
    final query = db.selectOnly(db.diaries)..addColumns([count]);
    final row = await query.getSingle();
    await DiaryWidgetService().publishCount(row.read(count) ?? 0);
  }

  Future<void> setBookmarked(String id, bool value) async {
    final web = _web;
    if (web != null) {
      await web.setBookmarked(id, value);
      notifyListeners();
      return;
    }
    await (db.update(db.diaries)..where((d) => d.id.equals(id))).write(
      db_drift.DiariesCompanion(isBookmarked: drift.Value(value)),
    );
    notifyListeners();
  }

  Future<void> deleteDiaryEntry(String id) async {
    final web = _web;
    if (web != null) {
      await web.deleteDiary(id);
      await _publishWidgetCount();
      notifyListeners();
      return;
    }
    await (db.delete(db.diaryBlocks)..where((b) => b.diaryId.equals(id))).go();
    await (db.delete(db.diaries)..where((d) => d.id.equals(id))).go();
    await _publishWidgetCount();
    notifyListeners();
  }

  Future<void> _replaceBlocks(String diaryId, List<DiaryBlock> blocks) async {
    await (db.delete(
      db.diaryBlocks,
    )..where((b) => b.diaryId.equals(diaryId))).go();
    if (blocks.isEmpty) return;
    await db.batch((batch) {
      batch.insertAll(db.diaryBlocks, [
        for (var i = 0; i < blocks.length; i++)
          db_drift.DiaryBlocksCompanion.insert(
            id: _uuid.v4(),
            diaryId: diaryId,
            position: blocks[i].position,
            type: blocks[i].type.name,
            content: drift.Value(blocks[i].content),
          ),
      ]);
    });
  }

  Future<void> renameTag(String oldName, String newName) async {
    await _changeTag(oldName, newName);
  }

  Future<void> deleteTag(String name) async {
    await _changeTag(name, null);
  }

  Future<void> _changeTag(String oldName, String? newName) async {
    final web = _web;
    if (web != null) {
      await web.changeTag(oldName, newName);
      notifyListeners();
      return;
    }
    await db.transaction(() async {
      final rows = await db.select(db.diaries).get();
      for (final row in rows) {
        final tags = _decodeTags(row.tags);
        if (!tags.contains(oldName)) continue;
        final updated = <String>{
          for (final tag in tags)
            if (tag != oldName) tag else ?newName,
        }.toList();
        await (db.update(db.diaries)..where((d) => d.id.equals(row.id))).write(
          db_drift.DiariesCompanion(tags: drift.Value(_encodeTags(updated))),
        );
      }
    });
    notifyListeners();
  }

  static String _encodeTags(List<String> tags) => jsonEncode(tags);

  static List<String> _decodeTags(String raw) {
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<List<DiaryEntry>> getAllDiaryEntries() async {
    final web = _web;
    if (web != null) return List<DiaryEntry>.from(web.diaries);
    final rows = await db.select(db.diaries).get();
    final entries = <DiaryEntry>[];
    for (final row in rows) {
      entries.add(await _rowToDiaryEntry(row));
    }
    return entries;
  }

  Future<List<DiaryBlock>> getPhotoBlocksForTopic(String topicId) async {
    final web = _web;
    if (web != null) {
      return [
        for (final e in web.diaries)
          if (e.topicId == topicId)
            for (final b in e.blocks)
              if (b.type == BlockType.photo) b,
      ];
    }
    final entries = await (db.select(
      db.diaries,
    )..where((d) => d.topicId.equals(topicId))).get();
    final photos = <DiaryBlock>[];
    for (final e in entries) {
      final blocks =
          await (db.select(db.diaryBlocks)
                ..where((b) => b.diaryId.equals(e.id) & b.type.equals('photo'))
                ..orderBy([(b) => drift.OrderingTerm.asc(b.position)]))
              .get();
      for (final b in blocks) {
        photos.add(
          DiaryBlock(
            position: b.position,
            type: BlockType.photo,
            content: b.content,
          ),
        );
      }
    }
    return photos;
  }

  Future<UserProfile> getProfile() async {
    final web = _web;
    if (web != null) return web.profile;
    final row = await db.select(db.userProfileTable).getSingleOrNull();
    if (row == null) {
      return const UserProfile(name: '', themeId: 'taki_sky', language: 'vi');
    }
    return UserProfile(
      name: row.name,
      avatar: row.avatar,
      bannerBg: row.bannerBg,
      themeId: row.themeId,
      language: row.language,
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final web = _web;
    if (web != null) {
      await web.saveProfile(profile);
      notifyListeners();
      return;
    }
    await db
        .into(db.userProfileTable)
        .insertOnConflictUpdate(
          db_drift.UserProfileTableCompanion.insert(
            id: const drift.Value(1),
            name: drift.Value(profile.name),
            avatar: drift.Value(profile.avatar),
            bannerBg: drift.Value(profile.bannerBg),
            themeId: drift.Value(profile.themeId),
            language: drift.Value(profile.language),
          ),
        );
    notifyListeners();
  }

  Future<List<String>> getSearchHistory() async {
    return List<String>.from(_web?.searchHistory ?? const []);
  }

  Future<void> saveSearchHistory(List<String> history) async {
    final web = _web;
    if (web == null) return;
    await web.setSearchHistory(history);
  }

  @override
  void dispose() {
    _web?.dispose();
    sqlite?.close();
    super.dispose();
  }
}
