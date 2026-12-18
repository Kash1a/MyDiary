import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../theme/app_theme.dart';

class MoodWeatherBar extends StatelessWidget {
  const MoodWeatherBar({
    super.key,
    required this.mood,
    this.customMoodLabel = '',
    required this.weather,
    required this.location,
    required this.weatherAutoEnabled,
    required this.locationDetailedEnabled,
    required this.onMoodChanged,
    this.onCustomMoodLabelChanged,
    required this.onWeatherChanged,
    required this.onLocationToggle,
    required this.onEditLocation,
    required this.onDetailedChanged,
    this.onRefreshGps,
    this.onRefreshWeather,
    this.gpsBusy = false,
    this.gpsStatus,
  });

  final Mood? mood;
  final String customMoodLabel;
  final Weather? weather;
  final Location location;
  final bool weatherAutoEnabled;
  final bool locationDetailedEnabled;
  final ValueChanged<Mood?> onMoodChanged;
  final ValueChanged<String>? onCustomMoodLabelChanged;
  final ValueChanged<Weather?> onWeatherChanged;
  final ValueChanged<bool> onLocationToggle;
  final VoidCallback onEditLocation;
  final VoidCallback? onRefreshGps;
  final VoidCallback? onRefreshWeather;
  final ValueChanged<bool> onDetailedChanged;
  final bool gpsBusy;
  final String? gpsStatus;

  static List<(Mood, String, IconData)> _moodItems(AppLocalizations l10n) => [
    (
      Mood.veryHappy,
      l10n.moodVeryHappy,
      Icons.sentiment_very_satisfied_outlined,
    ),
    (Mood.happy, l10n.moodHappy, Icons.sentiment_satisfied_outlined),
    (Mood.neutral, l10n.moodNeutral, Icons.sentiment_neutral_outlined),
    (Mood.unhappy, l10n.moodUnhappy, Icons.sentiment_dissatisfied_outlined),
    (
      Mood.veryUnhappy,
      l10n.moodVeryUnhappy,
      Icons.sentiment_very_dissatisfied_outlined,
    ),
    (Mood.custom, l10n.moodCustom, Icons.edit_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locationOn = location.name.isNotEmpty || location.latitude != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.moodLabel,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
        Wrap(
          key: const Key('mood_dropdown'),
          spacing: 4,
          children: [
            for (final item in _moodItems(l10n))
              IconButton(
                key: Key('mood_${item.$1.name}'),
                tooltip: item.$2,
                color: mood == item.$1
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                onPressed: () async {
                  if (item.$1 == Mood.custom) {
                    final confirmed = await showDialog<String>(
                      context: context,
                      builder: (ctx) {
                        final ctrl = TextEditingController(
                          text: customMoodLabel,
                        );
                        return AlertDialog(
                          title: Text(l10n.customMoodTitle),
                          content: TextField(
                            key: const Key('custom_mood_field'),
                            controller: ctrl,
                            autofocus: true,
                            style: TextStyle(
                              fontSize: AppTheme.inputFontSize(16),
                            ),
                            decoration: InputDecoration(
                              hintText: l10n.customMoodHint,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(l10n.cancelLabel),
                            ),
                            TextButton(
                              key: const Key('custom_mood_ok'),
                              onPressed: () =>
                                  Navigator.pop(ctx, ctrl.text),
                              child: Text(l10n.okLabel),
                            ),
                          ],
                        );
                      },
                    );
                    if (confirmed == null) return;
                    final trimmed = confirmed.trim();
                    if (trimmed.isNotEmpty) {
                      onMoodChanged(Mood.custom);
                      onCustomMoodLabelChanged?.call(trimmed);
                    } else {
                      onCustomMoodLabelChanged?.call('');
                      onMoodChanged(null);
                    }
                    return;
                  }
                  if (mood == item.$1) {
                    onMoodChanged(null);
                    return;
                  }
                  onMoodChanged(item.$1);
                },
                icon: Icon(item.$3),
              ),
          ],
        ),
        _WeatherSection(
          weather: weather,
          locationOn: locationOn,
          gpsBusy: gpsBusy,
          onRefresh: onRefreshWeather ?? onRefreshGps,
          onPicked: (c) => onWeatherChanged(
            c == null
                ? null
                : Weather(condition: c, source: WeatherSource.manual),
          ),
        ),
        SwitchListTile(
          key: const Key('location_toggle'),
          contentPadding: EdgeInsets.zero,
          title: Text(
            l10n.locationLabel,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
          subtitle: Text(
            gpsBusy
                ? (gpsStatus ?? l10n.gpsFetching)
                : (gpsStatus ??
                      (locationOn ? l10n.locationOn : l10n.locationOff)),
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
          value: locationOn,
          onChanged: gpsBusy ? null : onLocationToggle,
        ),
        if (locationOn)
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                key: const Key('edit_location'),
                onPressed: onEditLocation,
                icon: const Icon(Icons.edit, size: 16),
                label: Text(l10n.editLocation),
              ),
              TextButton.icon(
                key: const Key('refresh_gps'),
                onPressed: gpsBusy ? null : onRefreshGps,
                icon: gpsBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location, size: 16),
                label: Text(l10n.refreshGps),
              ),
            ],
          ),
        if (locationOn)
          SwitchListTile(
            key: const Key('detailed_address_switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.locationDetailed,
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
            value: locationDetailedEnabled,
            onChanged: onDetailedChanged,
          ),
      ],
    );
  }
}

String weatherConditionLabel(AppLocalizations l10n, WeatherCondition c) {
  return switch (c) {
    WeatherCondition.sunny => l10n.weatherSunny,
    WeatherCondition.cloudy => l10n.weatherCloudy,
    WeatherCondition.windy => l10n.weatherWindy,
    WeatherCondition.rainy => l10n.weatherRainy,
    WeatherCondition.snowy => l10n.weatherSnowy,
    WeatherCondition.foggy => l10n.weatherFoggy,
    WeatherCondition.partlyCloudy => l10n.weatherPartlyCloudy,
    WeatherCondition.overcast => l10n.weatherOvercast,
    WeatherCondition.drizzle => l10n.weatherDrizzle,
    WeatherCondition.heavyRain => l10n.weatherHeavyRain,
    WeatherCondition.thunderstorm => l10n.weatherThunderstorm,
    WeatherCondition.sleet => l10n.weatherSleet,
    WeatherCondition.hot => l10n.weatherHot,
    WeatherCondition.cold => l10n.weatherCold,
    WeatherCondition.clearNight => l10n.weatherClearNight,
    WeatherCondition.cloudyNight => l10n.weatherCloudyNight,
  };
}

IconData weatherConditionIcon(WeatherCondition c) {
  return switch (c) {
    WeatherCondition.sunny => Icons.wb_sunny_outlined,
    WeatherCondition.cloudy => Icons.cloud_outlined,
    WeatherCondition.windy => Icons.air,
    WeatherCondition.rainy => Icons.umbrella_outlined,
    WeatherCondition.snowy => Icons.ac_unit,
    WeatherCondition.foggy => Icons.blur_on,
    WeatherCondition.partlyCloudy => Icons.wb_cloudy_outlined,
    WeatherCondition.overcast => Icons.cloud_queue,
    WeatherCondition.drizzle => Icons.grain,
    WeatherCondition.heavyRain => Icons.water_drop,
    WeatherCondition.thunderstorm => Icons.thunderstorm_outlined,
    WeatherCondition.sleet => Icons.cloudy_snowing,
    WeatherCondition.hot => Icons.thermostat,
    WeatherCondition.cold => Icons.severe_cold,
    WeatherCondition.clearNight => Icons.nights_stay_outlined,
    WeatherCondition.cloudyNight => Icons.nightlight_outlined,
  };
}

class _WeatherSection extends StatelessWidget {
  const _WeatherSection({
    required this.weather,
    required this.locationOn,
    required this.gpsBusy,
    required this.onRefresh,
    required this.onPicked,
  });

  final Weather? weather;
  final bool locationOn;
  final bool gpsBusy;
  final VoidCallback? onRefresh;
  final ValueChanged<WeatherCondition?> onPicked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final current = weather;

    return Column(
      key: const Key('weather_dropdown'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.weatherLabel,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
        Wrap(
          spacing: 4,
          children: [
            for (final c in WeatherCondition.values)
              IconButton(
                key: Key('weather_chip_${c.name}'),
                tooltip: weatherConditionLabel(l10n, c),
                color: current?.condition == c
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                onPressed: () => onPicked(current?.condition == c ? null : c),
                icon: Icon(weatherConditionIcon(c)),
              ),
            if (locationOn)
              IconButton(
                key: const Key('weather_refresh'),
                tooltip: l10n.refreshGps,
                onPressed: gpsBusy ? null : onRefresh,
                icon: gpsBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
              ),
          ],
        ),
      ],
    );
  }
}
