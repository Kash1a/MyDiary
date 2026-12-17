class MemoItem {
  final String id;
  final String topicId;
  final String content;
  final bool isDone;
  final int sortOrder;

  const MemoItem({
    required this.id,
    required this.topicId,
    required this.content,
    required this.isDone,
    required this.sortOrder,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic_id': topicId,
    'content': content,
    'is_done': isDone,
    'sort_order': sortOrder,
  };

  factory MemoItem.fromJson(Map<String, dynamic> json) => MemoItem(
    id: json['id'] as String,
    topicId: json['topic_id'] as String,
    content: (json['content'] as String?) ?? '',
    isDone: (json['is_done'] as bool?) ?? false,
    sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
  );

  MemoItem copyWith({
    String? id,
    String? topicId,
    String? content,
    bool? isDone,
    int? sortOrder,
  }) => MemoItem(
    id: id ?? this.id,
    topicId: topicId ?? this.topicId,
    content: content ?? this.content,
    isDone: isDone ?? this.isDone,
    sortOrder: sortOrder ?? this.sortOrder,
  );

  @override
  bool operator ==(Object other) =>
      other is MemoItem &&
      other.id == id &&
      other.content == content &&
      other.isDone == isDone &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(id, content, isDone, sortOrder);
}
