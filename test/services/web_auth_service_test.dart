import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/services/web_auth_service.dart';

class TestPasskeys implements PasskeyPlatform {
  bool accepted = true;
  bool cancelled = false;
  @override
  bool get supported => true;
  @override
  Future<String?> register() async => cancelled ? null : 'credential-record';
  @override
  Future<bool> authenticate(String record) async => accepted;
}

void main() {
  test(
    'registration requires a configured PIN and successful PIN confirmation',
    () async {
      final store = MemoryAuthStore();
      final platform = TestPasskeys();
      final auth = AuthService(
        store: store,
        passkeys: WebAuthService(store: store, platform: platform),
        pbkdf2Iterations: 1000,
      );
      expect(await auth.registerPasskey('1234'), isFalse);
      await auth.setPin('1234');
      expect(await auth.registerPasskey('9999'), isFalse);
      expect(await auth.hasPasskey(), isFalse);
    },
  );

  test(
    'registered passkey survives reload and verifies before unlocking',
    () async {
      final store = MemoryAuthStore();
      final platform = TestPasskeys();
      final auth = AuthService(
        store: store,
        passkeys: WebAuthService(store: store, platform: platform),
        pbkdf2Iterations: 1000,
      );
      await auth.setPin('1234');
      expect(await auth.registerPasskey('1234'), isTrue);
      final reloaded = AuthService(
        store: store,
        passkeys: WebAuthService(store: store, platform: platform),
      );
      expect(await reloaded.hasPasskey(), isTrue);
      platform.accepted = false;
      expect(await reloaded.authenticatePasskey(), isFalse);
      platform.accepted = true;
      expect(await reloaded.authenticatePasskey(), isTrue);
      await reloaded.removePasskey();
      expect(await reloaded.hasPasskey(), isFalse);
    },
  );

  test('cancelled registration leaves PIN fallback usable', () async {
    final store = MemoryAuthStore();
    final platform = TestPasskeys()..cancelled = true;
    final auth = AuthService(
      store: store,
      passkeys: WebAuthService(store: store, platform: platform),
      pbkdf2Iterations: 1000,
    );
    await auth.setPin('1234');
    expect(await auth.registerPasskey('1234'), isFalse);
    expect(await auth.hasPasskey(), isFalse);
    expect(await auth.verifyPin('1234'), isTrue);
  });
}
