import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../models/contact_item.dart';
import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/memo_item.dart';
import '../models/topic.dart';
import '../models/user_profile.dart';

import 'database.dart' as db_drift;
import 'diary_widget_service.dart';

// ---------------------------------------------------------------------------
// Database Service (high-level operations)
// ---------------------------------------------------------------------------

/// High-level service exposing DAO-style operations and seeding the 3
/// default topics on first launch (SPEC §4.D).
class DatabaseService extends ChangeNotifier {
  final db_drift.AppDatabase db;
  final Uuid _uuid = const Uuid();

  DatabaseService({db_drift.AppDatabase? database})
    : db = database ?? db_drift.AppDatabase();

  Future<void> init() async {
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
        db_drift.TopicsCompanion.insert(
          id: _uuid.v4(),
          title: 'Memo',
          type: 'memo',
          sortOrder: const drift.Value(1),
        ),
        db_drift.TopicsCompanion.insert(
          id: _uuid.v4(),
          title: 'Contacts',
          type: 'contacts',
          sortOrder: const drift.Value(2),
        ),
      ]);
    });
    notifyListeners();
  }

  // --- Topics --------------------------------------------------------------

  Stream<List<Topic>> watchTopics() {
    final query = db.select(db.topics)
      ..orderBy([(t) => drift.OrderingTerm.asc(t.sortOrder)]);
    return query.watch().map((rows) => rows.map(_rowToTopic).toList());
  }

  Future<List<Topic>> getAllTopics() async {
    final rows = await (db.select(
      db.topics,
    )..orderBy([(t) => drift.OrderingTerm.asc(t.sortOrder)])).get();
    return rows.map(_rowToTopic).toList();
  }

  Future<void> upsertTopic(Topic topic) async {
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
    final query =
        (db.select(db.diaries)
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
      mood: moodFromName(row.mood),
      customMoodLabel: row.customMoodLabel,
      weather: Weather(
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
    final id = entry.id.isEmpty ? _uuid.v4() : entry.id;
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
            weatherCondition: drift.Value(entry.weather.condition.name),
            weatherTempC: drift.Value(entry.weather.temperatureC),
            weatherSource: drift.Value(entry.weather.source.name),
            locationName: drift.Value(entry.location.name),
            locationAddress: drift.Value(entry.location.address),
            latitude: drift.Value(entry.location.latitude),
            longitude: drift.Value(entry.location.longitude),
            isBookmarked: drift.Value(entry.isBookmarked),
            tags: drift.Value(_encodeTags(entry.tags)),
          ),
        );
    await _replaceBlocks(id, entry.blocks);
    await _publishWidgetCount();
    notifyListeners();
    return id;
  }

  Future<void> updateDiaryEntry(DiaryEntry entry) async {
    await (db.update(db.diaries)..where((d) => d.id.equals(entry.id))).write(
      db_drift.DiariesCompanion(
        createdAt: drift.Value(entry.createdAt),
        updatedAt: drift.Value(entry.updatedAt),
        title: drift.Value(entry.title),
        mood: drift.Value(moodToName(entry.mood)),
        customMoodLabel: drift.Value(entry.customMoodLabel),
        weatherCondition: drift.Value(entry.weather.condition.name),
        weatherTempC: drift.Value(entry.weather.temperatureC),
        weatherSource: drift.Value(entry.weather.source.name),
        locationName: drift.Value(entry.location.name),
        locationAddress: drift.Value(entry.location.address),
        latitude: drift.Value(entry.location.latitude),
        longitude: drift.Value(entry.location.longitude),
        isBookmarked: drift.Value(entry.isBookmarked),
        tags: drift.Value(_encodeTags(entry.tags)),
      ),
    );
    await _replaceBlocks(entry.id, entry.blocks);
    await _publishWidgetCount();
    notifyListeners();
  }

  Future<void> _publishWidgetCount() async {
    final count = db.diaries.id.count();
    final query = db.selectOnly(db.diaries)..addColumns([count]);
    final row = await query.getSingle();
    await DiaryWidgetService().publishCount(row.read(count) ?? 0);
  }

  Future<void> setBookmarked(String id, bool value) async {
    await (db.update(db.diaries)..where((d) => d.id.equals(id))).write(
      db_drift.DiariesCompanion(isBookmarked: drift.Value(value)),
    );
    notifyListeners();
  }

  Future<void> deleteDiaryEntry(String id) async {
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

  Stream<List<MemoItem>> watchMemos(String topicId) {
    final query = db.select(db.memos)
      ..where((m) => m.topicId.equals(topicId))
      ..orderBy([(m) => drift.OrderingTerm.asc(m.sortOrder)]);
    return query.watch().map((rows) => rows.map(_rowToMemo).toList());
  }

  Future<List<MemoItem>> getAllMemos() async {
    final rows = await (db.select(
      db.memos,
    )..orderBy([(m) => drift.OrderingTerm.asc(m.sortOrder)])).get();
    return rows.map(_rowToMemo).toList();
  }

  MemoItem _rowToMemo(db_drift.Memo row) => MemoItem(
    id: row.id,
    topicId: row.topicId,
    content: row.content,
    isDone: row.isDone,
    sortOrder: row.sortOrder,
  );

  Future<String> insertMemo(MemoItem item, {bool replace = false}) async {
    final id = item.id.isEmpty ? _uuid.v4() : item.id;
    await db
        .into(db.memos)
        .insert(
          db_drift.MemosCompanion.insert(
            id: id,
            topicId: item.topicId,
            content: item.content,
            isDone: drift.Value(item.isDone),
            sortOrder: drift.Value(item.sortOrder),
          ),
          mode: replace
              ? drift.InsertMode.insertOrReplace
              : drift.InsertMode.insert,
        );
    notifyListeners();
    return id;
  }

  Future<void> updateMemo(MemoItem item) async {
    await (db.update(db.memos)..where((m) => m.id.equals(item.id))).write(
      db_drift.MemosCompanion(
        content: drift.Value(item.content),
        isDone: drift.Value(item.isDone),
        sortOrder: drift.Value(item.sortOrder),
      ),
    );
    notifyListeners();
  }

  Future<void> deleteMemo(String id) async {
    await (db.delete(db.memos)..where((m) => m.id.equals(id))).go();
    notifyListeners();
  }

  Future<void> reorderMemos(List<MemoItem> items) async {
    await db.batch((batch) {
      for (var i = 0; i < items.length; i++) {
        batch.update(
          db.memos,
          db_drift.MemosCompanion(sortOrder: drift.Value(i)),
          where: (m) => m.id.equals(items[i].id),
        );
      }
    });
    notifyListeners();
  }

  Stream<List<ContactItem>> watchContacts(String topicId) {
    final query = db.select(db.contacts)
      ..where((c) => c.topicId.equals(topicId))
      ..orderBy([(c) => drift.OrderingTerm.asc(c.name)]);
    return query.watch().map((rows) => rows.map(_rowToContact).toList());
  }

  Future<List<ContactItem>> getAllContacts() async {
    final rows = await db.select(db.contacts).get();
    return rows.map(_rowToContact).toList();
  }

  ContactItem _rowToContact(db_drift.Contact row) => ContactItem(
    id: row.id,
    topicId: row.topicId,
    name: row.name,
    phone: row.phone,
    photo: row.photo,
    relation: row.relation,
    note: row.note,
  );

  Future<String> insertContact(ContactItem item, {bool replace = false}) async {
    final id = item.id.isEmpty ? _uuid.v4() : item.id;
    await db
        .into(db.contacts)
        .insert(
          db_drift.ContactsCompanion.insert(
            id: id,
            topicId: item.topicId,
            name: item.name,
            phone: drift.Value(item.phone),
            photo: drift.Value(item.photo),
            relation: drift.Value(item.relation),
            note: drift.Value(item.note),
          ),
          mode: replace
              ? drift.InsertMode.insertOrReplace
              : drift.InsertMode.insert,
        );
    notifyListeners();
    return id;
  }

  Future<void> updateContact(ContactItem item) async {
    await (db.update(db.contacts)..where((c) => c.id.equals(item.id))).write(
      db_drift.ContactsCompanion(
        name: drift.Value(item.name),
        phone: drift.Value(item.phone),
        photo: drift.Value(item.photo),
        relation: drift.Value(item.relation),
        note: drift.Value(item.note),
      ),
    );
    notifyListeners();
  }

  Future<void> deleteContact(String id) async {
    await (db.delete(db.contacts)..where((c) => c.id.equals(id))).go();
    notifyListeners();
  }

  Future<List<DiaryEntry>> getAllDiaryEntries() async {
    final rows = await db.select(db.diaries).get();
    final entries = <DiaryEntry>[];
    for (final row in rows) {
      entries.add(await _rowToDiaryEntry(row));
    }
    return entries;
  }

  Future<List<DiaryBlock>> getPhotoBlocksForTopic(String topicId) async {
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

  @override
  void dispose() {
    db.close();
    super.dispose();
  }
}
