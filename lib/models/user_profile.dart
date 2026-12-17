class UserProfile {
  final String name;
  final String? avatar; // relative path
  final String? bannerBg; // relative path
  final String themeId;
  final String language; // 'vi' | 'en' | 'ja'

  const UserProfile({
    required this.name,
    this.avatar,
    this.bannerBg,
    required this.themeId,
    required this.language,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'avatar': avatar,
    'banner_bg': bannerBg,
    'theme_id': themeId,
    'language': language,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: (json['name'] as String?) ?? '',
    avatar: json['avatar'] as String?,
    bannerBg: json['banner_bg'] as String?,
    themeId: (json['theme_id'] as String?) ?? 'taki_sky',
    language: (json['language'] as String?) ?? 'vi',
  );

  UserProfile copyWith({
    String? name,
    String? avatar,
    String? bannerBg,
    String? themeId,
    String? language,
  }) => UserProfile(
    name: name ?? this.name,
    avatar: avatar ?? this.avatar,
    bannerBg: bannerBg ?? this.bannerBg,
    themeId: themeId ?? this.themeId,
    language: language ?? this.language,
  );

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.name == name &&
      other.themeId == themeId &&
      other.language == language;

  @override
  int get hashCode => Object.hash(name, themeId, language);
}
