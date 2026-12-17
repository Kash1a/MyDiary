import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'web_file_download.dart'
    if (dart.library.js_interop) 'web_file_download_web.dart';

class PickedBackupFile {
  const PickedBackupFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Web-safe pick (file input) and save (blob + anchor download).
class WebFileService {
  WebFileService({this.picker, this.saver});

  final Future<PickedBackupFile?> Function()? picker;
  final Future<void> Function(Uint8List bytes, String suggestedName)? saver;

  Future<PickedBackupFile?> pickImportFile() async {
    if (picker != null) return picker!();
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    if (file == null) return null;
    return PickedBackupFile(name: file.name, bytes: await file.readAsBytes());
  }

  Future<void> saveExportFile(Uint8List bytes, String suggestedName) async {
    if (saver != null) {
      await saver!(bytes, suggestedName);
      return;
    }
    await downloadBytes(bytes, suggestedName);
  }
}
