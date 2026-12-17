import 'diary_block.dart';

/// Sentinel topic id for the cross-notebook "Saved" timeline filter.
const bookmarkedFilterId = '__bookmarked__';

/// Parse a tag field: comma-separated, with optional double quotes so a tag
/// may contain a comma.
List<String> parseTagInput(String raw) {
  final tags = <String>[];
  final buf = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < raw.length; i++) {
    final c = raw[i];
    if (c == '"') {
      inQuotes = !inQuotes;
      continue;
    }
    if (c == ',' && !inQuotes) {
      final t = buf.toString().trim();
      if (t.isNotEmpty) tags.add(t);
      buf.clear();
      continue;
    }
    buf.write(c);
  }
  final last = buf.toString().trim();
  if (last.isNotEmpty) tags.add(last);
  return tags;
}

enum Mood { veryHappy, happy, neutral, unhappy, veryUnhappy, custom }

String moodToName(Mood? mood) => switch (mood) {
  null => '',
  Mood.veryHappy => 'very_happy',
  Mood.veryUnhappy => 'very_unhappy',
  _ => mood.name,
};

Mood? moodFromName(String? name) {
  if (name == null || name.isEmpty || name == 'none') return null;
  return switch (name) {
    'very_happy' => Mood.veryHappy,
    'very_unhappy' => Mood.veryUnhappy,
    'happy' => Mood.happy,
    'unhappy' => Mood.unhappy,
    'custom' => Mood.custom,
    'neutral' => Mood.neutral,
    _ => Mood.neutral,
  };
}

enum WeatherCondition {
  sunny,
  cloudy,
  windy,
  rainy,
  snowy,
  foggy,
  partlyCloudy,
  overcast,
  drizzle,
  heavyRain,
  thunderstorm,
  sleet,
  hot,
  cold,
  clearNight,
  cloudyNight,
}

WeatherCondition weatherConditionFromName(String name) =>
    WeatherCondition.values.firstWhere(
      (e) => e.name == name,
      orElse: () => throw ArgumentError('Unknown weather condition: $name'),
    );

enum WeatherSource { manual, auto }

WeatherSource weatherSourceFromName(String name) =>
    WeatherSource.values.firstWhere(
      (e) => e.name == name,
      orElse: () => throw ArgumentError('Unknown weather source: $name'),
    );

/// Weather recorded on a diary entry.
///
/// [temperatureC] is present only when [source] is [WeatherSource.auto]
/// (SPEC §6.1).
class Weather {
  final WeatherCondition condition;
  final int? temperatureC;
  final WeatherSource source;

  const Weather({
    required this.condition,
    this.temperatureC,
    required this.source,
  });

  Map<String, dynamic> toJson() => {
    'condition': condition.name,
    if (temperatureC != null) 'temperature_c': temperatureC,
    'source': source.name,
  };

  factory Weather.fromJson(Map<String, dynamic> json) {
    final condition = json['condition'] as String?;
    if (condition == null || condition.isEmpty) {
      throw ArgumentError('Unknown weather condition');
    }
    return Weather(
      condition: weatherConditionFromName(condition),
      temperatureC: (json['temperature_c'] as num?)?.toInt(),
      source: weatherSourceFromName(json['source'] as String? ?? 'manual'),
    );
  }

  Weather copyWith({
    WeatherCondition? condition,
    int? temperatureC,
    WeatherSource? source,
  }) => Weather(
    condition: condition ?? this.condition,
    temperatureC: temperatureC ?? this.temperatureC,
    source: source ?? this.source,
  );

  @override
  bool operator ==(Object other) =>
      other is Weather &&
      other.condition == condition &&
      other.temperatureC == temperatureC &&
      other.source == source;

  @override
  int get hashCode => Object.hash(condition, temperatureC, source);
}

/// Location recorded on a diary entry.
///
/// [name] is the short area name; [address] is the detailed street address,
/// only stored when the user opts in (SPEC §4.B). Coordinates are rounded to
/// 2 decimals (~1 km) and may be absent for manual entry.
class Location {
  final String name;
  final String? address;
  final double? latitude;
  final double? longitude;

  const Location({
    required this.name,
    this.address,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory Location.fromJson(Map<String, dynamic> json) => Location(
    name: (json['name'] as String?) ?? '',
    address: json['address'] as String?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );

  Location copyWith({
    String? name,
    String? address,
    double? latitude,
    double? longitude,
  }) => Location(
    name: name ?? this.name,
    address: address ?? this.address,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
  );

  @override
  bool operator ==(Object other) =>
      other is Location &&
      other.name == name &&
      other.address == address &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(name, address, latitude, longitude);
}

class DiaryEntry {
  final String id;
  final String topicId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String title;
  final Mood? mood;
  final String customMoodLabel;
  final Weather? weather;
  final Location location;
  final List<DiaryBlock> blocks;
  final bool isBookmarked;
  final List<String> tags;

  const DiaryEntry({
    required this.id,
    required this.topicId,
    required this.createdAt,
    required this.updatedAt,
    required this.title,
    this.mood,
    this.customMoodLabel = '',
    this.weather,
    required this.location,
    required this.blocks,
    this.isBookmarked = false,
    this.tags = const [],
  });

  /// True when the entry contains at least one photo block
  /// (drives the paperclip icon on the card, SPEC §3.2a).
  bool get hasPhoto => blocks.any((b) => b.type == BlockType.photo);

  /// First text block content, used as the card snippet.
  String get snippet {
    for (final b in blocks) {
      if (b.type == BlockType.text && b.content.trim().isNotEmpty) {
        return b.content.trim();
      }
    }
    return '';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic_id': topicId,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
    'title': title,
    'mood': moodToName(mood),
    'custom_mood_label': customMoodLabel,
    'weather': weather?.toJson(),
    'location': location.toJson(),
    'blocks': blocks.map((b) => b.toJson()).toList(),
    'is_bookmarked': isBookmarked,
    'tags': tags,
  };

  factory DiaryEntry.fromJson(Map<String, dynamic> json) => DiaryEntry(
    id: json['id'] as String,
    topicId: json['topic_id'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
    title: (json['title'] as String?) ?? '',
    mood: moodFromName(json['mood'] as String?),
    customMoodLabel: (json['custom_mood_label'] as String?) ?? '',
    weather: () {
      final raw = json['weather'];
      if (raw is! Map<String, dynamic>) return null;
      if (raw.isEmpty || (raw['condition'] as String?)?.isEmpty == true) {
        return null;
      }
      try {
        return Weather.fromJson(raw);
      } catch (_) {
        return null;
      }
    }(),
    location: Location.fromJson(
      json['location'] as Map<String, dynamic>? ?? {},
    ),
    blocks: (json['blocks'] as List? ?? [])
        .map((b) => DiaryBlock.fromJson(b as Map<String, dynamic>))
        .toList(),
    isBookmarked: (json['is_bookmarked'] as bool?) ?? false,
    tags: (json['tags'] as List?)?.cast<String>() ?? [],
  );

  DiaryEntry copyWith({
    String? id,
    String? topicId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    Mood? mood,
    String? customMoodLabel,
    Weather? weather,
    Location? location,
    List<DiaryBlock>? blocks,
    bool? isBookmarked,
    List<String>? tags,
  }) => DiaryEntry(
    id: id ?? this.id,
    topicId: topicId ?? this.topicId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    title: title ?? this.title,
    mood: mood ?? this.mood,
    customMoodLabel: customMoodLabel ?? this.customMoodLabel,
    weather: weather ?? this.weather,
    location: location ?? this.location,
    blocks: blocks ?? this.blocks,
    isBookmarked: isBookmarked ?? this.isBookmarked,
    tags: tags ?? this.tags,
  );
}
