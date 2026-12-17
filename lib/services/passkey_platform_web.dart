import 'dart:js_interop';

import 'passkey_platform.dart';

@JS('diaryPasskeys.supported')
external JSBoolean _supported();
@JS('diaryPasskeys.register')
external JSPromise<JSString?> _register();
@JS('diaryPasskeys.authenticate')
external JSPromise<JSBoolean> _authenticate(JSString record);

class _BrowserPasskeys implements PasskeyPlatform {
  @override
  bool get supported {
    try {
      return _supported().toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> register() async => (await _register().toDart)?.toDart;

  @override
  Future<bool> authenticate(String record) async =>
      (await _authenticate(record.toJS).toDart).toDart;
}

PasskeyPlatform createPasskeyPlatform() => _BrowserPasskeys();
