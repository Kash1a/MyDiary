import 'dart:typed_data';

import 'web_share_stub.dart' if (dart.library.js_interop) 'web_share_web.dart';

Future<bool> shareBackupFile(Uint8List bytes, String filename) =>
    shareBackupFileImpl(bytes, filename);
