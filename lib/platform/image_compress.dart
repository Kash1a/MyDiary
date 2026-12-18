import 'dart:typed_data';

import 'image_compress_stub.dart'
    if (dart.library.js_interop) 'image_compress_web.dart';

Future<Uint8List> compressImageForWeb(
  Uint8List bytes, {
  int maxSide = 1440,
  double quality = 0.8,
}) => compressImageForWebImpl(bytes, maxSide: maxSide, quality: quality);
