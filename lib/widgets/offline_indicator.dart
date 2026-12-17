import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import 'pwa_ux_state.dart';

class OfflineIndicator extends StatelessWidget {
  const OfflineIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    final ux = context.watch<PwaUxState>();
    if (ux.online) return const SizedBox.shrink();
    return Semantics(
      container: true,
      liveRegion: true,
      label: "You're offline. Changes saved locally.",
      child: Material(
        color: AppTheme.textPrimary,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            "You're offline. Changes saved locally.",
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
