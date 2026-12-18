import 'dart:js_interop';
import 'dart:typed_data';

@JS('URL')
extension type _URL(JSObject _) implements JSObject {
  external static String createObjectURL(JSAny blob);
  external static void revokeObjectURL(String url);
}

@JS('Blob')
extension type _Blob._(JSObject _) implements JSObject {
  external factory _Blob(JSArray<JSAny> parts);
}

@JS('document')
external _Doc get _document;

extension type _Doc(JSObject _) implements JSObject {
  external JSObject createElement(String tag);
}

extension type _Anchor(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}

Future<void> downloadBytesImpl(Uint8List bytes, String suggestedName) async {
  final blob = _Blob([bytes.toJS].toJS);
  final url = _URL.createObjectURL(blob);
  final a = _document.createElement('a') as _Anchor;
  a.href = url;
  a.download = suggestedName;
  a.click();
  _URL.revokeObjectURL(url);
}
