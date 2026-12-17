import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/appearance_config.dart';

import '../theme/app_theme.dart';

class PaperEditorSurface extends StatelessWidget {
  const PaperEditorSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color:
          context.watch<AppTheme>().appearance.background.type ==
              BackgroundType.theme
          ? AppTheme.surface
          : Colors.transparent,
      child: child,
    );
  }
}
