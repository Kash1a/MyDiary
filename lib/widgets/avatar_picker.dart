import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import 'profile_image.dart';

class AvatarPicker extends StatelessWidget {
  const AvatarPicker({
    super.key,
    this.relativePath,
    this.storage,
    this.onGallery,
    this.onCamera,
  });

  final String? relativePath;
  final StorageService? storage;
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
          child: ClipOval(
            child: SizedBox.expand(
              child: ProfileImage(
                path: relativePath,
                storage: storage,
                fallback: const Icon(
                  Icons.person,
                  size: 40,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ),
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
