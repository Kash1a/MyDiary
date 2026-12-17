import 'package:material_ui/material_ui.dart';

import '../theme/liquid_glass_theme.dart';

class PaperEditorSurface extends StatelessWidget {
  const PaperEditorSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: LiquidGlassTheme.of(context).sheetBackground,
      child: child,
    );
  }
}
