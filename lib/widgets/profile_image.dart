import 'package:flutter/foundation.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../services/storage_service.dart';

class ProfileImage extends StatelessWidget {
  const ProfileImage({
    super.key,
    required this.path,
    required this.fallback,
    this.storage,
  });

  final String? path;
  final Widget fallback;
  final StorageService? storage;

  @override
  Widget build(BuildContext context) {
    if (path == null) return fallback;
    if (kIsWeb) {
      return FutureBuilder<Uint8List?>(
        future: (storage ?? StorageService()).readImageBytes(path!),
        builder: (context, snapshot) => snapshot.data == null
            ? fallback
            : Image.memory(
                snapshot.data!,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      );
    }
    return FutureBuilder<File>(
      future: (storage ?? StorageService()).getImageFile(path!),
      builder: (context, snapshot) {
        final file = snapshot.data;
        if (file == null) return fallback;
        return Image.file(
          file,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      },
    );
  }
}
