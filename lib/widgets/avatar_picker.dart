import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class AvatarPicker extends StatelessWidget {
  const AvatarPicker({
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
    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: AppTheme.hairlineTaki,
          child: relativePath == null
              ? const Icon(
                  Icons.person,
                  size: 40,
                  color: AppTheme.textSecondary,
                )
              : const Icon(Icons.check, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              key: const Key('avatar_gallery'),
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library),
              label: Text(l10n.gallery),
            ),
            TextButton.icon(
              key: const Key('avatar_camera'),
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
