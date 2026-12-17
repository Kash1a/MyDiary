import 'dart:convert';

enum BackgroundType { theme, solid, gradient, image }

class BackgroundConfig {
  const BackgroundConfig({
    this.type = BackgroundType.theme,
    this.preset = 0,
    this.imagePath,
    this.overlayOpacity = 0.7,
  });

  final BackgroundType type;
  final int preset;
  final String? imagePath;
  final double overlayOpacity;

  BackgroundConfig copyWith({
    BackgroundType? type,
    int? preset,
    String? imagePath,
    double? overlayOpacity,
  }) => BackgroundConfig(
    type: type ?? this.type,
    preset: preset ?? this.preset,
    imagePath: imagePath ?? this.imagePath,
    overlayOpacity: overlayOpacity ?? this.overlayOpacity,
  );

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'preset': preset,
    'imagePath': imagePath,
    'overlayOpacity': overlayOpacity,
  };

  factory BackgroundConfig.fromJson(Map<String, dynamic> json) {
    final type =
        BackgroundType.values
            .where((value) => value.name == json['type'])
            .firstOrNull ??
        BackgroundType.theme;
    final preset = json['preset'];
    final opacity = json['overlayOpacity'];
    final path = json['imagePath'];
    return BackgroundConfig(
      type: type,
      preset: preset is int && preset >= 0 ? preset : 0,
      imagePath:
          path is String && path.startsWith('images/') && !path.contains('..')
          ? path
          : null,
      overlayOpacity: opacity is num && opacity.isFinite
          ? opacity.toDouble().clamp(0.0, 1.0)
          : 0.7,
    );
  }
}

class AppearanceConfig {
  const AppearanceConfig({this.background = const BackgroundConfig()});
  final BackgroundConfig background;

  String encode() => jsonEncode({'background': background.toJson()});

  static AppearanceConfig decode(String? value) {
    if (value == null) return const AppearanceConfig();
    try {
      final json = jsonDecode(value);
      if (json is! Map<String, dynamic> ||
          json['background'] is! Map<String, dynamic>) {
        return const AppearanceConfig();
      }
      return AppearanceConfig(
        background: BackgroundConfig.fromJson(
          json['background'] as Map<String, dynamic>,
        ),
      );
    } on FormatException {
      return const AppearanceConfig();
    }
  }
}
