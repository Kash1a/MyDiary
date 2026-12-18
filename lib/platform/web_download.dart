import 'dart:typed_data';

import 'web_download_stub.dart'
    if (dart.library.js_interop) 'web_download_web.dart';

Future<void> downloadBytes(Uint8List bytes, String suggestedName) =>
    downloadBytesImpl(bytes, suggestedName);
