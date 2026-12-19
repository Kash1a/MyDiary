import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../platform/web_download.dart';
import 'auth_service.dart';
import '../platform/web_share.dart';
import 'app_lock_guard.dart';

class PickedBackupFile {
  const PickedBackupFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Web-safe pick (file input) and save (share API, else blob download).
class WebFileService {
  WebFileService({this.picker, this.saver, this.auth});

  final Future<PickedBackupFile?> Function()? picker;
  final AuthService? auth;
  final Future<void> Function(Uint8List bytes, String suggestedName)? saver;

  Future<PickedBackupFile?> pickImportFile() async {
    return AppLockGuard.runSuppressed(() async {
      if (picker != null) return picker!();
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['zip'],
      );
      if (file == null) return null;
      return PickedBackupFile(
        name: file.name,
        bytes: await file.readAsBytes(),
      );
    });
  }

  Future<void> saveExportFile(Uint8List bytes, String suggestedName) async {
    if (saver != null) {
      await saver!(bytes, suggestedName);
      return;
    }
    await AppLockGuard.runSuppressed(() async {
      final shared = await shareBackupFile(bytes, suggestedName);
      if (shared) return;
      await downloadBytes(bytes, suggestedName);
    });
  }
}
