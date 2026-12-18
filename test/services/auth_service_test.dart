import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:my_diary/services/auth_service.dart';

void main() {
  late AuthService auth;
  late DateTime now;
  late MemoryAuthStore store;

  setUp(() async {
    now = DateTime.utc(2026, 1, 1);
    store = MemoryAuthStore();
    auth = AuthService(
      store: store,
      pbkdf2Iterations: 1000,
      clock: () => now,
      biometricFn: () async => true,
    );
    await auth.init();
  });

  test('suppresses lifecycle locking with reference counting and releases on error', () async {
    expect(auth.isLockSuppressed, isFalse);
    final action = auth.runWithLockSuppressed(
      () async {
        expect(auth.isLockSuppressed, isTrue);
        final nested = auth.runWithLockSuppressed(() async {
          expect(auth.lockSuppressionCount, 2);
          return 'nested';
        }, suppressionDelay: Duration.zero);
        expect(await nested, 'nested');
        expect(auth.lockSuppressionCount, 1);
        throw StateError('picker failed');
      },
      suppressionDelay: Duration.zero,
      maxSuppressionDuration: const Duration(minutes: 5),
    );

    await expectLater(action, throwsStateError);
    expect(auth.lockSuppressionCount, 0);
    expect(auth.isLockSuppressed, isFalse);
  });

  test('suppression releases after cancellation and null results', () async {
    final result = await auth.runWithLockSuppressed(
      () async => null,
      suppressionDelay: Duration.zero,
    );
    expect(result, isNull);
    expect(auth.lockSuppressionCount, 0);
  });

  test('rejects PIN outside 4-6 digits', () async {
    expect(await auth.setPin('123'), isFalse);
    expect(await auth.setPin('1234567'), isFalse);
    expect(await auth.setPin('12ab'), isFalse);
    expect(await auth.isPinSet(), isFalse);
  });

  test('setPin and verifyPin with KDF+salt', () async {
    expect(await auth.setPin('2468'), isTrue);
    expect(await auth.isPinSet(), isTrue);
    expect(auth.pinLength, 4);
    expect(await auth.verifyPin('2468'), isTrue);
    expect(await auth.verifyPin('0000'), isFalse);
  });

  test('clearPin removes stored PIN', () async {
    expect(await auth.setPin('2468'), isTrue);
    await auth.clearPin();
    expect(await auth.isPinSet(), isFalse);
    expect(auth.pinLength, isNull);
    expect(await auth.verifyPin('2468'), isFalse);
  });

  test('5 wrong PINs lock for 10s, then 30s, then 60s', () async {
    await auth.setPin('1111');
    for (var i = 0; i < 5; i++) {
      expect(await auth.verifyPin('0000'), isFalse);
    }
    expect(auth.failedAttemptsInRound, 0);
    expect(auth.lockoutRound, 1);
    expect(auth.lockoutDuration.inSeconds, 10);
    expect(auth.isLocked, isTrue);
    expect(await auth.verifyPin('1111'), isFalse);
    expect(auth.failedAttemptsInRound, 0);

    now = now.add(const Duration(seconds: 11));
    expect(auth.isLocked, isFalse);
    for (var i = 0; i < 5; i++) {
      expect(await auth.verifyPin('0000'), isFalse);
    }
    expect(auth.lockoutRound, 2);
    expect(auth.lockoutDuration.inSeconds, 30);
    expect(auth.isLocked, isTrue);

    now = now.add(const Duration(seconds: 31));
    for (var i = 0; i < 5; i++) {
      expect(await auth.verifyPin('0000'), isFalse);
    }
    expect(auth.lockoutRound, 3);
    expect(auth.lockoutDuration.inSeconds, 60);

    now = now.add(const Duration(seconds: 61));
    for (var i = 0; i < 5; i++) {
      expect(await auth.verifyPin('0000'), isFalse);
    }
    expect(auth.lockoutRound, 4);
    expect(auth.lockoutDuration.inSeconds, 300);

    now = now.add(const Duration(seconds: 301));
    for (var i = 0; i < 5; i++) {
      expect(await auth.verifyPin('0000'), isFalse);
    }
    expect(auth.lockoutRound, 5);
    expect(auth.lockoutDuration.inSeconds, 300);
    expect(auth.isLocked, isTrue);
  });

  test('lockoutSecondsForRound is 300 from round 4 onward', () {
    expect(AuthService.lockoutSecondsForRound(1), 10);
    expect(AuthService.lockoutSecondsForRound(2), 30);
    expect(AuthService.lockoutSecondsForRound(3), 60);
    expect(AuthService.lockoutSecondsForRound(4), 300);
    expect(AuthService.lockoutSecondsForRound(9), 300);
  });

  test(
    'device credential recovery clears PIN and lockout, keeps store data',
    () async {
      await store.write('diary_keep', 'entry');
      await auth.setPin('1111');
      for (var i = 0; i < 5; i++) {
        await auth.verifyPin('0000');
      }
      expect(auth.isLocked, isTrue);

      auth = AuthService(
        store: store,
        pbkdf2Iterations: 1000,
        clock: () => now,
        deviceSupportedFn: () async => true,
        deviceCredentialFn: () async => true,
      );
      await auth.init();
      expect(await auth.recoverForgottenPin(), isTrue);
      expect(auth.lastDeviceAuthBiometricOnly, isFalse);
      expect(await auth.isPinSet(), isFalse);
      expect(auth.failedAttemptsInRound, 0);
      expect(auth.lockoutRound, 0);
      expect(auth.lockoutUntilEpochMs, isNull);
      expect(auth.isLocked, isFalse);
      expect(await store.read('diary_keep'), 'entry');
    },
  );

  test('recoverForgottenPin fails safely when device has no lock', () async {
    await auth.setPin('1111');
    auth = AuthService(
      store: store,
      pbkdf2Iterations: 1000,
      clock: () => now,
      deviceSupportedFn: () async => false,
      deviceCredentialFn: () async => true,
    );
    await auth.init();
    expect(await auth.recoverForgottenPin(), isFalse);
    expect(await auth.isPinSet(), isTrue);
  });

  test('lockout state is restored from storage', () async {
    await auth.setPin('1111');
    for (var i = 0; i < 5; i++) {
      await auth.verifyPin('0000');
    }
    expect(auth.isLocked, isTrue);

    final restored = AuthService(
      store: store,
      pbkdf2Iterations: 1000,
      clock: () => now,
    );
    await restored.init();
    expect(restored.lockoutRound, 1);
    expect(restored.isLocked, isTrue);
    expect(restored.lockoutRemaining.inSeconds, 10);
  });

  test('correct PIN resets lockout counters', () async {
    await auth.setPin('1111');
    for (var i = 0; i < 3; i++) {
      await auth.verifyPin('0000');
    }
    expect(auth.failedAttemptsInRound, 3);
    expect(await auth.verifyPin('1111'), isTrue);
    expect(auth.failedAttemptsInRound, 0);
    expect(auth.lockoutRound, 0);
    expect(auth.isLocked, isFalse);
  });

  test('attempts during lockout do not increase the counter', () async {
    await auth.setPin('1111');
    for (var i = 0; i < 5; i++) {
      await auth.verifyPin('0000');
    }
    expect(auth.lockoutRound, 1);
    expect(auth.isLocked, isTrue);
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.lockoutRound, 1);
    expect(auth.failedAttemptsInRound, 0);
  });

  test('biometric locks after 3 failures', () async {
    var fails = 0;
    auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      clock: () => now,
      biometricFn: () async {
        fails += 1;
        return false;
      },
    );
    await auth.init();
    await auth.setPin('1111');
    expect(await auth.authenticateBiometric(), isFalse);
    expect(await auth.authenticateBiometric(), isFalse);
    expect(auth.biometricLocked, isFalse);
    expect(await auth.authenticateBiometric(), isFalse);
    expect(auth.biometricLocked, isTrue);
    expect(auth.biometricFails, 3);
    expect(await auth.authenticateBiometric(), isFalse);
    expect(fails, 3);
  });

  test('temporaryLockout immediately disables biometrics', () async {
    auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      clock: () => now,
      biometricFn: () async {
        throw const LocalAuthException(
          code: LocalAuthExceptionCode.temporaryLockout,
        );
      },
    );
    await auth.init();
    expect(await auth.authenticateBiometric(), isFalse);
    expect(auth.biometricLocked, isTrue);
  });
}
