import 'dart:js_interop';
import 'dart:typed_data';

@JS('navigator')
external JSNavigator get _navigator;

extension type JSNavigator(JSObject _) implements JSObject {
  external bool canShare([JSObject? data]);
  external JSPromise<JSAny?> share(JSObject data);
}

@JS('File')
extension type JSFile._(JSObject _) implements JSObject {
  external factory JSFile(
    JSArray<JSAny> bits,
    String name, [
    JSObject? options,
  ]);
}

Future<bool> shareBackupFileImpl(Uint8List bytes, String filename) async {
  try {
    final file = JSFile(
      [bytes.toJS].toJS,
      filename,
      {'type': 'application/zip'}.jsify() as JSObject,
    );
    final data = {
      'files': [file].toJS,
      'title': 'My Diary backup',
      'text': filename,
    }.jsify() as JSObject;
    if (!_navigator.canShare(data)) return false;
    await _navigator.share(data).toDart;
    return true;
  } catch (_) {
    return false;
  }
}
