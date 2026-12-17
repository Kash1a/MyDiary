import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

Future<void> downloadBytes(Uint8List bytes, String suggestedName) async {
  await FilePicker.saveFile(fileName: suggestedName, bytes: bytes);
}
