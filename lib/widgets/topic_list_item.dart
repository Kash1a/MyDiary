import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/topic.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';

class TopicListItem extends StatelessWidget {
  const TopicListItem({
    super.key,
    required this.topic,
    this.count = 0,
    this.onTap,
  });

  final Topic topic;
  final int count;
  final VoidCallback? onTap;

  Color get _barColor {
    final hex = topic.color.replaceAll('#', '');
    if (hex.length == 6) {
      return Color(int.parse('FF$hex', radix: 16));
    }
    return AppTheme.takiSkyAccent;
  }

  IconData get _icon {
    switch (topic.type) {
      case TopicType.diary:
        return Icons.book_outlined;
      case TopicType.memo:
        return Icons.sticky_note_2_outlined;
      case TopicType.contacts:
        return Icons.people_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final glass = LiquidGlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Material(
        color: glass.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(glass.cardRadius),
          side: BorderSide(color: glass.glassBorderTop, width: 0.8),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(glass.cardRadius),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(glass.cardRadius),
              border: Border(
                left: BorderSide(color: _barColor, width: 4),
              ),
            ),
            child: ListTile(
          leading: Icon(_icon, color: theme.accent),
          title: Text(
            topic.title,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: topic.subtitle.isEmpty
              ? null
              : Text(
                  topic.subtitle,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
          trailing: Text(
            '$count',
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: AppTheme.textSecondary,
            ),
          ),
            ),
          ),
        ),
      ),
    );
  }
}
