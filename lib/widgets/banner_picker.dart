import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class BannerPicker extends StatelessWidget {
  const BannerPicker({
    super.key,
    this.relativePath,
    this.onGallery,
    this.onCamera,
  });

  final String? relativePath;
  final VoidCallback? onGallery;
  final VoidCallback? onCamera;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 96,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              relativePath == null ? l10n.banner : l10n.bannerPicked,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              key: const Key('banner_gallery'),
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library),
              label: Text(l10n.gallery),
            ),
            TextButton.icon(
              key: const Key('banner_camera'),
              onPressed: onCamera,
              icon: const Icon(Icons.camera_alt),
              label: Text(l10n.camera),
            ),
          ],
        ),
      ],
    );
  }
}
