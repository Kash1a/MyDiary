import 'auth_service.dart';
import 'passkey_platform.dart';
import 'passkey_platform_stub.dart'
    if (dart.library.js_interop) 'passkey_platform_web.dart'
    as platform;

export 'passkey_platform.dart';

/// Local UI lock only: no remote account, no diary encryption.
class WebAuthService {
  WebAuthService({required this.store, PasskeyPlatform? platform})
    : _platform = platform ?? platformFactory();

  static PasskeyPlatform platformFactory() => platform.createPasskeyPlatform();
  static const _key = 'web_passkey_v1';
  final AuthStore store;
  final PasskeyPlatform _platform;

  bool get supported => _platform.supported;
  Future<bool> hasCredential() async => await store.read(_key) != null;

  Future<bool> register() async {
    if (!supported) return false;
    try {
      final record = await _platform.register();
      if (record == null) return false;
      await store.write(_key, record);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate() async {
    if (!supported) return false;
    try {
      final record = await store.read(_key);
      return record != null && await _platform.authenticate(record);
    } catch (_) {
      return false;
    }
  }

  Future<void> remove() => store.delete(_key);
}
