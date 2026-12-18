import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/appearance_config.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'appearance_background.dart';
import 'custom_gradient_picker.dart';
import 'web_app_frame.dart';

class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  Future<void> _pickImage(BuildContext context) async {
    final theme = context.read<AppTheme>();
    final l10n = AppLocalizations.of(context);
    try {
      final image = await (context.read<AuthService?>() ?? AuthService())
          .runWithLockSuppressed(
            () => ImagePicker().pickImage(
              source: ImageSource.gallery,
              requestFullMetadata: false,
            ),
          );
      if (image == null) return;
      final path = await StorageService().saveImageBytes(
        await image.readAsBytes(),
        p.extension(image.name),
      );
      await theme.setAppearance(
        AppearanceConfig(
          background: theme.appearance.background.copyWith(
            type: BackgroundType.image,
            imagePath: path,
          ),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.backgroundImageError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final config = theme.appearance.background;
    final l10n = AppLocalizations.of(context);
    void update(BackgroundConfig background) =>
        theme.setAppearance(AppearanceConfig(background: background));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: AppTheme.backgroundPreviewHeight,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AppearanceBackground(
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(l10n.backgroundPreview),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        RadioGroup<BackgroundType>(
          groupValue: config.type,
          onChanged: (value) {
            if (value == null) return;
            if (value == BackgroundType.image && config.imagePath == null) {
              _pickImage(context);
              return;
            }
            update(config.copyWith(type: value));
          },
          child: Column(
            children: [
              RadioListTile(
                value: BackgroundType.theme,
                title: Text(l10n.backgroundDefault),
              ),
              RadioListTile(
                value: BackgroundType.solid,
                title: Text(l10n.backgroundSolid),
              ),
              RadioListTile(
                value: BackgroundType.gradient,
                title: Text(l10n.backgroundGradient),
              ),
              RadioListTile(
                value: BackgroundType.image,
                title: Text(l10n.backgroundImage),
              ),
            ],
          ),
        ),
        if (config.type == BackgroundType.solid)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: List.generate(
                AppTheme.backgroundColors.length,
                (index) => Tooltip(
                  message: '${index + 1}',
                  child: IconButton.filledTonal(
                    onPressed: () => update(config.copyWith(preset: index)),
                    icon: Icon(
                      config.preset == index
                          ? Icons.check_circle
                          : Icons.circle,
                      color: AppTheme.backgroundColors[index],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (config.type == BackgroundType.gradient)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (
                  var index = 0;
                  index < AppTheme.backgroundGradients.length;
                  index++
                )
                  Tooltip(
                    message: '${index + 1}',
                    child: IconButton.filledTonal(
                      key: Key('gradient_preset_$index'),
                      onPressed: () => update(config.copyWith(preset: index)),
                      icon: Icon(
                        config.preset == index
                            ? Icons.check_circle
                            : Icons.circle,
                        color: AppTheme.backgroundGradients[index].first,
                      ),
                    ),
                  ),
                IconButton.filledTonal(
                  key: const Key('gradient_custom'),
                  onPressed: () {
                    final customIndex = AppTheme.backgroundGradients.length;
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      constraints: const BoxConstraints(
                        maxWidth: WebAppFrame.maxWidth,
                      ),
                      builder: (ctx) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                          child: SingleChildScrollView(
                            child: CustomGradientPicker(
                              start: Color(config.gradientStart),
                              end: Color(config.gradientEnd),
                              onApply: (start, end) => update(
                                config.copyWith(
                                  type: BackgroundType.gradient,
                                  preset: customIndex,
                                  gradientStart: start.toARGB32(),
                                  gradientEnd: end.toARGB32(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                  icon: config.preset == AppTheme.backgroundGradients.length
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(config.gradientStart),
                                Color(config.gradientEnd),
                              ],
                            ),
                          ),
                          child: const SizedBox(width: 24, height: 24),
                        )
                      : const Icon(Icons.palette_outlined),
                ),
              ],
            ),
          ),
        if (config.type == BackgroundType.image) ...[
          TextButton.icon(
            onPressed: () => _pickImage(context),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l10n.chooseBackgroundImage),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.backgroundOverlay),
          ),
          Slider(
            value: config.overlayOpacity,
            onChanged: (value) =>
                update(config.copyWith(overlayOpacity: value)),
          ),
        ],
        TextButton.icon(
          onPressed: () => theme.setAppearance(const AppearanceConfig()),
          icon: const Icon(Icons.restart_alt),
          label: Text(l10n.resetBackground),
        ),
      ],
    );
  }
}
