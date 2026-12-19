import 'dart:js_interop';

@JS('sessionStorage')
external _Storage? get _sessionStorage;

extension type _Storage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

const _key = 'picker_bypass_until';

Future<String?> readPickerBypassUntilImpl() async {
  try {
    return _sessionStorage?.getItem(_key);
  } catch (_) {
    return null;
  }
}

Future<bool> writePickerBypassUntilImpl(String value) async {
  try {
    _sessionStorage?.setItem(_key, value);
    return _sessionStorage != null;
  } catch (_) {
    return false;
  }
}

Future<void> clearPickerBypassUntilImpl() async {
  try {
    _sessionStorage?.removeItem(_key);
  } catch (_) {}
}
