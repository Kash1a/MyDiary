import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('URL')
extension type _URL(JSObject _) implements JSObject {
  external static String createObjectURL(JSAny blob);
  external static void revokeObjectURL(String url);
}

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts, [JSObject? options]);
}

@JS('document')
external _Doc get _document;

extension type _Doc(JSObject _) implements JSObject {
  external JSObject createElement(String tag);
}

extension type _Image(JSObject _) implements JSObject {
  external set src(String value);
  external int get naturalWidth;
  external int get naturalHeight;
  external JSPromise<JSAny?> decode();
}

extension type _Canvas(JSObject _) implements JSObject {
  external set width(int value);
  external set height(int value);
  external JSObject? getContext(String type);
  external void toBlob(JSFunction callback, [String? type, JSAny? quality]);
}

extension type _Ctx(JSObject _) implements JSObject {
  external void drawImage(JSObject image, num dx, num dy, num dw, num dh);
}

@JS('FileReader')
extension type _FileReader._(JSObject _) implements JSObject {
  external factory _FileReader();
  external set onloadend(JSFunction? f);
  external set onerror(JSFunction? f);
  external JSAny? get result;
  external void readAsArrayBuffer(JSAny blob);
}

Future<Uint8List> compressImageForWebImpl(
  Uint8List bytes, {
  int maxSide = 1440,
  double quality = 0.8,
}) async {
  try {
    final blob = _Blob(
      [bytes.toJS].toJS,
      {'type': 'application/octet-stream'}.jsify() as JSObject,
    );
    final url = _URL.createObjectURL(blob);
    try {
      final img = _document.createElement('img') as _Image;
      img.src = url;
      await img.decode().toDart;
      var w = img.naturalWidth;
      var h = img.naturalHeight;
      if (w <= 0 || h <= 0) return bytes;
      if (w <= maxSide && h <= maxSide && bytes.length < 400 * 1024) {
        return bytes;
      }
      final scale = maxSide / (w > h ? w : h);
      if (scale < 1) {
        w = (w * scale).round();
        h = (h * scale).round();
      }
      final canvas = _document.createElement('canvas') as _Canvas;
      canvas.width = w;
      canvas.height = h;
      final ctx = canvas.getContext('2d');
      if (ctx == null) return bytes;
      _Ctx(ctx).drawImage(img, 0, 0, w, h);
      final completer = Completer<Uint8List>();
      canvas.toBlob(
        (JSAny? out) {
          if (out == null) {
            completer.complete(bytes);
            return;
          }
          _blobToBytes(_Blob._(out as JSObject)).then(completer.complete);
        }.toJS,
        'image/jpeg',
        quality.toJS,
      );
      final out = await completer.future;
      return out.isEmpty ? bytes : out;
    } finally {
      _URL.revokeObjectURL(url);
    }
  } catch (_) {
    return bytes;
  }
}

Future<Uint8List> _blobToBytes(_Blob blob) {
  final completer = Completer<Uint8List>();
  final reader = _FileReader();
  reader.onloadend = (JSAny _) {
    final result = reader.result;
    if (result == null) {
      completer.complete(Uint8List(0));
      return;
    }
    completer.complete((result as JSArrayBuffer).toDart.asUint8List());
  }.toJS;
  reader.onerror = (JSAny _) {
    completer.complete(Uint8List(0));
  }.toJS;
  reader.readAsArrayBuffer(blob);
  return completer.future;
}
