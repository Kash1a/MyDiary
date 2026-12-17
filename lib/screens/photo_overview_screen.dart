import 'package:flutter/foundation.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../widgets/liquid_glass.dart';
import 'photo_viewer_screen.dart';

class PhotoOverviewScreen extends StatelessWidget {
  const PhotoOverviewScreen({super.key, required this.topic, this.storage});

  final Topic topic;
  final StorageService? storage;

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();
    final l10n = AppLocalizations.of(context);
    final glass = LiquidGlassTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: glass.canvasGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: LiquidGlassIconButton(
              icon: Icons.arrow_back,
              tooltip: l10n.closeLabel,
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          title: Text(
            l10n.photoOverview,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
        body: FutureBuilder(
          future: db.getPhotoBlocksForTopic(topic.id),
          builder: (context, snapshot) {
            final photos = snapshot.data ?? [];
            if (photos.isEmpty) {
              return Center(
                child: Text(
                  l10n.noPhotos,
                  style: const TextStyle(fontFamily: AppTheme.fontFamily),
                ),
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
              itemCount: photos.length,
              itemBuilder: (context, i) {
                final path = photos[i].content;
                return GestureDetector(
                  onTap: () async {
                    final svc = storage ?? StorageService();
                    final bytes = kIsWeb
                        ? await svc.readImageBytes(path)
                        : null;
                    final file = kIsWeb ? null : await svc.getImageFile(path);
                    if (!context.mounted) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PhotoViewerScreen(
                          imageFile: file,
                          imageBytes: bytes,
                          heroTag: path,
                        ),
                      ),
                    );
                  },
                  child: Hero(
                    tag: path,
                    child: _Thumb(relativePath: path, storage: storage),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.relativePath, this.storage});
  final String relativePath;
  final StorageService? storage;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return FutureBuilder<Uint8List?>(
        future: (storage ?? StorageService()).readImageBytes(relativePath),
        builder: (context, snap) => snap.data == null
            ? const Icon(Icons.image_outlined)
            : Image.memory(snap.data!, fit: BoxFit.cover),
      );
    }
    return FutureBuilder<File>(
      future: (storage ?? StorageService()).getImageFile(relativePath),
      builder: (context, snap) {
        final file = snap.data;
        if (file != null && file.existsSync()) {
          return Image.file(file, fit: BoxFit.cover);
        }
        return const ColoredBox(
          color: AppTheme.listBackgroundTaki,
          child: Icon(Icons.image_outlined),
        );
      },
    );
  }
}
