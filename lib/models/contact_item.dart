class ContactItem {
  final String id;
  final String topicId;
  final String name;
  final String phone;
  final String? photo; // relative path
  final String? relation;
  final String? note;

  const ContactItem({
    required this.id,
    required this.topicId,
    required this.name,
    required this.phone,
    this.photo,
    this.relation,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic_id': topicId,
    'name': name,
    'phone': phone,
    'photo': photo,
    'relation': relation,
    'note': note,
  };

  factory ContactItem.fromJson(Map<String, dynamic> json) => ContactItem(
    id: json['id'] as String,
    topicId: json['topic_id'] as String,
    name: (json['name'] as String?) ?? '',
    phone: (json['phone'] as String?) ?? '',
    photo: json['photo'] as String?,
    relation: json['relation'] as String?,
    note: json['note'] as String?,
  );

  ContactItem copyWith({
    String? id,
    String? topicId,
    String? name,
    String? phone,
    String? photo,
    String? relation,
    String? note,
  }) => ContactItem(
    id: id ?? this.id,
    topicId: topicId ?? this.topicId,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    photo: photo ?? this.photo,
    relation: relation ?? this.relation,
    note: note ?? this.note,
  );

  @override
  bool operator ==(Object other) =>
      other is ContactItem &&
      other.id == id &&
      other.name == name &&
      other.phone == phone;

  @override
  int get hashCode => Object.hash(id, name, phone);
}
