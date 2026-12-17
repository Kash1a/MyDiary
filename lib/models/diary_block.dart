enum BlockType { text, photo }

BlockType blockTypeFromName(String name) => BlockType.values.firstWhere(
  (e) => e.name == name,
  orElse: () => throw ArgumentError('Unknown block type: $name'),
);

/// A single content block inside a diary entry.
///
/// [content] holds the text for [BlockType.text] blocks, or a relative image
/// path (e.g. `images/img_1.jpg`) for [BlockType.photo] blocks.
class DiaryBlock {
  final int position;
  final BlockType type;
  final String content;

  const DiaryBlock({
    required this.position,
    required this.type,
    required this.content,
  });

  Map<String, dynamic> toJson() => {
    'position': position,
    'type': type.name,
    'content': content,
  };

  factory DiaryBlock.fromJson(Map<String, dynamic> json) => DiaryBlock(
    position: (json['position'] as num).toInt(),
    type: blockTypeFromName(json['type'] as String),
    content: (json['content'] as String?) ?? '',
  );

  DiaryBlock copyWith({int? position, BlockType? type, String? content}) =>
      DiaryBlock(
        position: position ?? this.position,
        type: type ?? this.type,
        content: content ?? this.content,
      );

  @override
  bool operator ==(Object other) =>
      other is DiaryBlock &&
      other.position == position &&
      other.type == type &&
      other.content == content;

  @override
  int get hashCode => Object.hash(position, type, content);
}
