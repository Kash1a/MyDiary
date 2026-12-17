import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class PhotoViewerScreen extends StatelessWidget {
  const PhotoViewerScreen({
    super.key,
    this.imageBytes,
    this.heroTag,
    this.onDelete,
  });

  final Uint8List? imageBytes;
  final String? heroTag;
  final VoidCallback? onDelete;

  bool get _hasBytes => imageBytes != null && imageBytes!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (_hasBytes) {
      image = Image.memory(
        imageBytes!,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, color: Colors.white, size: 48),
      );
    } else {
      image = const Icon(Icons.broken_image, color: Colors.white, size: 48);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          'Ảnh',
          style: TextStyle(fontFamily: AppTheme.fontFamily),
        ),
        actions: [
          if (onDelete != null)
            IconButton(
              key: const Key('delete_photo'),
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
        ],
      ),
      body: Center(
        child: _hasBytes
            ? InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: heroTag == null
                    ? image
                    : Hero(tag: heroTag!, child: image),
              )
            : image,
      ),
    );
  }
}
