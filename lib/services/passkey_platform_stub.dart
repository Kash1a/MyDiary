import 'passkey_platform.dart';

class _UnsupportedPasskeys implements PasskeyPlatform {
  @override
  bool get supported => false;
  @override
  Future<String?> register() async => null;
  @override
  Future<bool> authenticate(String record) async => false;
}

PasskeyPlatform createPasskeyPlatform() => _UnsupportedPasskeys();
