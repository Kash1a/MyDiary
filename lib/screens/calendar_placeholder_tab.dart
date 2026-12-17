import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Calendar tab placeholder (Phase 2 will implement real calendar).
class CalendarPlaceholderTab extends StatelessWidget {
  const CalendarPlaceholderTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 56,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            'Calendar (Phase 2)',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: AppTheme.textSecondary,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
