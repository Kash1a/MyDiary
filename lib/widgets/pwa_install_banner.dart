import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'pwa_ux_state.dart';

export 'pwa_ux_state.dart';

class PWAInstallBanner extends StatelessWidget {
  const PWAInstallBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ux = context.watch<PwaUxState>();
    if (!ux.canInstall || ux.installed) return const SizedBox.shrink();
    return Semantics(
      container: true,
      label: 'Install My Diary',
      child: Material(
        color: AppTheme.takiSkyAccent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Install My Diary',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    color: Colors.white,
                  ),
                ),
              ),
              TextButton(
                onPressed: ux.dismissInstall,
                child: const Text(
                  'Later',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              FilledButton(
                onPressed: ux.install,
                child: Text(AppLocalizations.of(context).installLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
