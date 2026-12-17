import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';

class ImportResult {
  const ImportResult({
    this.topics = 0,
    this.diaries = 0,
    this.warnings = const [],
    this.ok = true,
  });

  final int topics;
  final int diaries;
  final List<String> warnings;
  final bool ok;
}

/// Strictly additive merge for backup / legacy import (Android + Web).
class BackupMerge {
  static const defaultTitles = {
    'my diary',
    'nhật ký của tôi',
    'マイ日記',
    '日記',
  };

  static String normalizeTitle(String title) =>
      title.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  static bool isDefaultTitle(String title) =>
      defaultTitles.contains(normalizeTitle(title));

  static bool looksDefault({
    required Topic topic,
    bool isDefaultFlag = false,
  }) =>
      isDefaultFlag || isDefaultTitle(topic.title);

  static Topic? currentDefault(List<Topic> existing) {
    final diary = existing.where((t) => t.type == TopicType.diary).toList();
    if (diary.isEmpty) return null;
    return diary.cast<Topic?>().firstWhere(
          (t) => isDefaultTitle(t!.title),
          orElse: () => diary.first,
        );
  }

  /// Maps backup topic ids onto existing notebooks. Does not mutate [existing].
  static Map<String, String> topicIdRemap({
    required List<Topic> existing,
    required List<Topic> incoming,
    List<bool>? incomingIsDefault,
  }) {
    final remap = <String, String>{};
    final byId = {for (final t in existing) t.id: t};
    final byName = <String, Topic>{};
    for (final t in existing.where((t) => t.type == TopicType.diary)) {
      byName.putIfAbsent(normalizeTitle(t.title), () => t);
    }
    final defaultTopic = currentDefault(existing);

    for (var i = 0; i < incoming.length; i++) {
      final topic = incoming[i];
      if (topic.type != TopicType.diary) continue;
      final flag = incomingIsDefault != null &&
          i < incomingIsDefault.length &&
          incomingIsDefault[i];
      if (looksDefault(topic: topic, isDefaultFlag: flag) &&
          defaultTopic != null) {
        remap[topic.id] = defaultTopic.id;
        continue;
      }
      final sameId = byId[topic.id];
      if (sameId != null) {
        remap[topic.id] = sameId.id;
        continue;
      }
      final sameName = byName[normalizeTitle(topic.title)];
      if (sameName != null) {
        remap[topic.id] = sameName.id;
        continue;
      }
      remap[topic.id] = topic.id;
    }
    return remap;
  }

  static String textContent(DiaryEntry entry) => entry.blocks
      .where((b) => b.type == BlockType.text)
      .map((b) => b.content)
      .join('\n');

  static bool sameCreatedAt(DateTime a, DateTime b) =>
      (a.millisecondsSinceEpoch - b.millisecondsSinceEpoch).abs() < 1000;

  static bool isDuplicate(DiaryEntry existing, DiaryEntry incoming) {
    if (existing.id == incoming.id) return true;
    if (existing.topicId != incoming.topicId) return false;
    return sameCreatedAt(existing.createdAt, incoming.createdAt) &&
        existing.title.trim() == incoming.title.trim() &&
        textContent(existing) == textContent(incoming);
  }

  static bool shouldSkipEntry(
    DiaryEntry incoming,
    List<DiaryEntry> existing,
  ) {
    return existing.any((e) => isDuplicate(e, incoming));
  }
}
