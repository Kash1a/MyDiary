enum TopicType { diary, memo, contacts }

TopicType topicTypeFromName(String name) => TopicType.values.firstWhere(
  (e) => e.name == name,
  orElse: () => throw ArgumentError('Unknown topic type: $name'),
);

class Topic {
  final String id;
  final String title;
  final String subtitle;
  final String color; // hex, e.g. '#4A90E2'
  final TopicType type;
  final int sortOrder;

  const Topic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.type,
    required this.sortOrder,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'color': color,
    'type': type.name,
    'sort_order': sortOrder,
  };

  factory Topic.fromJson(Map<String, dynamic> json) => Topic(
    id: json['id'] as String,
    title: json['title'] as String,
    subtitle: (json['subtitle'] as String?) ?? '',
    color: (json['color'] as String?) ?? '#4A90E2',
    type: topicTypeFromName(json['type'] as String),
    sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
  );

  Topic copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? color,
    TopicType? type,
    int? sortOrder,
  }) => Topic(
    id: id ?? this.id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    color: color ?? this.color,
    type: type ?? this.type,
    sortOrder: sortOrder ?? this.sortOrder,
  );

  @override
  bool operator ==(Object other) =>
      other is Topic &&
      other.id == id &&
      other.title == title &&
      other.subtitle == subtitle &&
      other.color == color &&
      other.type == type &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(id, title, subtitle, color, type, sortOrder);
}
