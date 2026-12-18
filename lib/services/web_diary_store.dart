import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../models/user_profile.dart';
import '../platform/idb_kv.dart';
import 'storage_service.dart';

/// Browser JSON persistence for diaries (IndexedDB, with SharedPreferences migration).
class WebDiaryStore {
  WebDiaryStore({SharedPreferences? prefs, Uuid? uuid, IdbKv? kv})
    : _injectedPrefs = prefs,
      _uuid = uuid ?? const Uuid(),
      _kv = kv ?? createIdbKv();

  static const storeKey = 'web_diary_store_v1';
  static const migratedKey = 'web_diary_store_idb_migrated_v1';

  final SharedPreferences? _injectedPrefs;
  final Uuid _uuid;
  final IdbKv _kv;
  SharedPreferences? _prefs;

  List<Topic> topics = [];
  List<DiaryEntry> diaries = [];
  UserProfile profile = const UserProfile(
    name: '',
    themeId: 'taki_sky',
    language: 'vi',
  );
  List<String> searchHistory = [];

  final _topicsCtrl = StreamController<List<Topic>>.broadcast();
  final _diariesCtrl = StreamController<(String topicId, List<DiaryEntry>)>.broadcast();

  Stream<List<Topic>> watchTopics() {
    return Stream.multi((listener) {
      listener.add(List.unmodifiable(topics));
      final sub = _topicsCtrl.stream.listen(listener.add);
      listener
        ..onCancel = sub.cancel
        ..onPause = sub.pause
        ..onResume = sub.resume;
    });
  }

  Stream<List<DiaryEntry>> watchDiaryEntries(String topicId) {
    return Stream.multi((listener) {
      listener.add(_entriesFor(topicId));
      final sub = _diariesCtrl.stream.listen((e) {
        if (e.$1 == topicId) listener.add(e.$2);
      });
      listener
        ..onCancel = sub.cancel
        ..onPause = sub.pause
        ..onResume = sub.resume;
    });
  }

  Future<void> load() async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    var raw = await _kv.getString(storeKey);
    if (raw == null || raw.isEmpty) {
      final legacy = _prefs!.getString(storeKey);
      if (legacy != null && legacy.isNotEmpty) {
        await _kv.setString(storeKey, legacy);
        raw = legacy;
        await _migrateImages();
        await _prefs!.setBool(migratedKey, true);
      }
    }
    if (raw == null || raw.isEmpty) {
      if (topics.isEmpty) {
        topics = [
          Topic(
            id: _uuid.v4(),
            title: 'My Diary',
            subtitle: '',
            color: '#4A90E2',
            type: TopicType.diary,
            sortOrder: 0,
          ),
        ];
        await persist();
      }
      return;
    }
    final map = jsonDecode(raw) as Map<String, dynamic>;
    topics = (map['topics'] as List? ?? [])
        .map((e) => Topic.fromJson(e as Map<String, dynamic>))
        .toList();
    diaries = (map['diaries'] as List? ?? [])
        .map((e) => DiaryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    final profileJson = map['profile'] as Map<String, dynamic>?;
    if (profileJson != null) {
      profile = UserProfile.fromJson(profileJson);
    }
    searchHistory = (map['search_history'] as List? ?? [])
        .map((e) => e.toString())
        .toList();
    if (topics.isEmpty) {
      topics = [
        Topic(
          id: _uuid.v4(),
          title: 'My Diary',
          subtitle: '',
          color: '#4A90E2',
          type: TopicType.diary,
          sortOrder: 0,
        ),
      ];
      await persist();
    }
  }

  Future<void> _migrateImages() async {
    _prefs ??= _injectedPrefs ?? await SharedPreferences.getInstance();
    for (final key in _prefs!.getKeys()) {
      if (!key.startsWith('image:')) continue;
      final value = _prefs!.getString(key);
      if (value == null) continue;
      final existing = await _kv.getString(key);
      if (existing == null) {
        await _kv.setString(key, value);
      }
    }
  }

  void _broadcast() {
    _topicsCtrl.add(List.unmodifiable(topics));
    final ids = {...topics.map((t) => t.id), ...diaries.map((d) => d.topicId)};
    for (final id in ids) {
      _diariesCtrl.add((id, _entriesFor(id)));
    }
    _diariesCtrl.add((bookmarkedFilterId, _entriesFor(bookmarkedFilterId)));
  }

  Future<void> persist() async {
    _broadcast();
    try {
      await _kv.setString(
        storeKey,
        jsonEncode({
          'topics': topics.map((t) => t.toJson()).toList(),
          'diaries': diaries.map((d) => d.toJson()).toList(),
          'profile': profile.toJson(),
          'search_history': searchHistory,
        }),
      );
    } catch (e) {
      if (e is StorageQuotaException) rethrow;
      final msg = e.toString().toLowerCase();
      if (msg.contains('quota')) throw const StorageQuotaException();
      rethrow;
    }
  }

  List<DiaryEntry> _entriesFor(String topicId) {
    final list =
        (topicId == bookmarkedFilterId
              ? diaries.where((d) => d.isBookmarked)
              : diaries.where((d) => d.topicId == topicId))
            .toList()
          ..sort((a, b) {
            final c = b.createdAt.compareTo(a.createdAt);
            if (c != 0) return c;
            return b.id.compareTo(a.id);
          });
    return list;
  }

  Future<void> upsertTopic(Topic topic) async {
    final i = topics.indexWhere((t) => t.id == topic.id);
    if (i >= 0) {
      topics[i] = topic;
    } else {
      topics.add(topic);
    }
    topics.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    await persist();
  }

  Future<void> wipeAll() async {
    topics = [];
    diaries = [];
    searchHistory = [];
    profile = const UserProfile(
      name: '',
      themeId: 'taki_sky',
      language: 'vi',
    );
    await persist();
  }

  Future<void> deleteTopic(String id) async {
    topics.removeWhere((t) => t.id == id);
    diaries.removeWhere((d) => d.topicId == id);
    await persist();
  }

  Future<String> upsertDiary(DiaryEntry entry) async {
    final id = entry.id.isEmpty ? _uuid.v4() : entry.id;
    final stored = entry.id.isEmpty ? entry.copyWith(id: id) : entry;
    final i = diaries.indexWhere((d) => d.id == id);
    if (i >= 0) {
      diaries[i] = stored;
    } else {
      diaries.add(stored);
    }
    await persist();
    return id;
  }

  Future<void> deleteDiary(String id) async {
    diaries.removeWhere((d) => d.id == id);
    await persist();
  }

  Future<void> setBookmarked(String id, bool value) async {
    final i = diaries.indexWhere((d) => d.id == id);
    if (i < 0) return;
    diaries[i] = diaries[i].copyWith(isBookmarked: value);
    await persist();
  }

  Future<void> changeTag(String oldName, String? newName) async {
    diaries = [
      for (final d in diaries)
        if (!d.tags.contains(oldName))
          d
        else
          d.copyWith(
            tags: {
              for (final tag in d.tags)
                if (tag != oldName) tag else ?newName,
            }.toList(),
          ),
    ];
    await persist();
  }

  Future<void> saveProfile(UserProfile value) async {
    profile = value;
    await persist();
  }

  Future<void> setSearchHistory(List<String> value) async {
    searchHistory = List.of(value);
    await persist();
  }

  void dispose() {
    _topicsCtrl.close();
    _diariesCtrl.close();
  }
}
