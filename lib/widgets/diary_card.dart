import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../utils/date_formatters.dart';

/// Two-column timeline card: thin day number + weekday | title, time, snippet, status icons.
class DiaryCard extends StatelessWidget {
  const DiaryCard({super.key, required this.entry, this.onTap});

  final DiaryEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final glass = LiquidGlassTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final date = entry.createdAt;
    final day = DateFormatters.dayNumber(date);
    final weekday = DateFormatters.weekdayAbbrev(context, date);
    final time = DateFormatters.timeHm(context, date);
    final snippet = entry.snippet;
    final hasTitle = entry.title.trim().isNotEmpty;
    final radius = BorderRadius.circular(glass.cardRadius);
    final hasLocation = entry.location.name.trim().isNotEmpty;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Material(
          color: glass.cardBackground,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: glass.glassBorderTop, width: 0.8),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 44,
                    child: Column(
                      children: [
                        Text(
                          day,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                            color: colors.primary,
                            height: 1.0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          weekday,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                hasTitle
                                    ? entry.title
                                    : snippet.isNotEmpty
                                    ? snippet
                                    : l10n.untitled,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              time,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        if (hasTitle && snippet.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            snippet,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              height: 1.35,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (entry.isBookmarked)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Icon(
                                  Icons.bookmark,
                                  size: 15,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            if (entry.weather != null)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _weatherIcon(
                                  entry.weather!.condition,
                                  colors.onSurfaceVariant,
                                ),
                              ),
                            if (entry.hasPhoto)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 15,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            if (hasLocation)
                              Icon(
                                Icons.place_outlined,
                                size: 15,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _weatherIcon(WeatherCondition condition, Color color) {
    IconData icon;
    switch (condition) {
      case WeatherCondition.sunny:
        icon = Icons.wb_sunny_outlined;
      case WeatherCondition.cloudy:
        icon = Icons.cloud_outlined;
      case WeatherCondition.windy:
        icon = Icons.air_outlined;
      case WeatherCondition.rainy:
        icon = Icons.grain_outlined;
      case WeatherCondition.snowy:
        icon = Icons.ac_unit_outlined;
      case WeatherCondition.foggy:
        icon = Icons.cloud_outlined;
      case WeatherCondition.partlyCloudy:
        icon = Icons.wb_cloudy_outlined;
      case WeatherCondition.overcast:
        icon = Icons.cloud_queue;
      case WeatherCondition.drizzle:
        icon = Icons.grain;
      case WeatherCondition.heavyRain:
        icon = Icons.water_drop;
      case WeatherCondition.thunderstorm:
        icon = Icons.thunderstorm_outlined;
      case WeatherCondition.sleet:
        icon = Icons.cloudy_snowing;
      case WeatherCondition.hot:
        icon = Icons.thermostat;
      case WeatherCondition.cold:
        icon = Icons.severe_cold;
      case WeatherCondition.clearNight:
        icon = Icons.nights_stay_outlined;
      case WeatherCondition.cloudyNight:
        icon = Icons.nightlight_outlined;
    }
    return Icon(icon, size: 15, color: color);
  }
}
