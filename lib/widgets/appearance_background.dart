import 'package:flutter/foundation.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/appearance_config.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'app_motion.dart';

class AppearanceBackground extends StatefulWidget {
  const AppearanceBackground({
    super.key,
    required this.child,
    this.useDarkThemeBackground = false,
  });
  final Widget child;
  final bool useDarkThemeBackground;

  @override
  State<AppearanceBackground> createState() => _AppearanceBackgroundState();
}

class _AppearanceBackgroundState extends State<AppearanceBackground> {
  String? _imagePath;
  Future<File>? _imageFuture;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final config = theme.appearance.background;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fallback = dark
        ? AppTheme.backgroundOverlayDark
        : theme.listBackground;
    Widget background;
    switch (config.type) {
      case BackgroundType.theme:
        background = const SizedBox.expand();
      case BackgroundType.solid:
        background = ColoredBox(
          key: const Key('appearance_background_solid'),
          color:
              AppTheme.backgroundColors[config.preset %
                  AppTheme.backgroundColors.length],
        );
      case BackgroundType.gradient:
        background = DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: config.preset == AppTheme.backgroundGradients.length
                  ? [Color(config.gradientStart), Color(config.gradientEnd)]
                  : AppTheme.backgroundGradients[config.preset % AppTheme.backgroundGradients.length],
            ),
          ),
        );
      case BackgroundType.image:
        if (_imagePath != config.imagePath) {
          _imagePath = config.imagePath;
          _imageFuture = _imagePath == null
              ? null
              : (kIsWeb ? null : StorageService().getImageFile(_imagePath!));
        }
        if (kIsWeb) {
          background = FutureBuilder<Uint8List?>(
            future: _imagePath == null
                ? null
                : StorageService().readImageBytes(_imagePath!),
            builder: (context, snapshot) => snapshot.data == null
                ? ColoredBox(color: fallback)
                : Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(color: fallback),
                  ),
          );
          break;
        }
        background = FutureBuilder<File>(
          future: _imageFuture,
          builder: (context, snapshot) => snapshot.hasData
              ? Image.file(
                  snapshot.data!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => ColoredBox(color: fallback),
                )
              : ColoredBox(color: fallback),
        );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: motionDuration(context),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeOutCubic,
          child: dark && widget.useDarkThemeBackground && config.type != BackgroundType.gradient
              ? const SizedBox.expand(key: ValueKey('dark_theme_background'))
              : Stack(
                  key: ValueKey(
                    '${config.type}-${config.preset}-${config.imagePath}-${config.overlayOpacity}-${config.gradientStart}-${config.gradientEnd}-$dark',
                  ),
                  fit: StackFit.expand,
                  children: [
                    background,
                    if (dark && config.type == BackgroundType.gradient)
                      ColoredBox(color: AppTheme.backgroundOverlayDark.withValues(alpha: AppTheme.backgroundGradientDarkOpacity)),
                    if (config.type == BackgroundType.image)
                      ColoredBox(
                        color:
                            (dark
                                    ? AppTheme.backgroundOverlayDark
                                    : AppTheme.backgroundOverlayLight)
                                .withValues(alpha: config.overlayOpacity),
                      ),
                  ],
                ),
        ),
        widget.child,
      ],
    );
  }
}
