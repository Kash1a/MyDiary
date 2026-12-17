import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';

class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Color accent = AppTheme.takiSkyAccent;
    try {
      accent = context.watch<AppTheme>().accent;
    } catch (_) {}
    final bg = selected ? accent : AppTheme.surface;
    final fg = selected ? Colors.white : AppTheme.textPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: Material(
        color: bg,
        shape: StadiumBorder(side: BorderSide(color: accent)),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
