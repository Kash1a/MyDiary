import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/auth_service.dart';

void main() {
  late AuthService auth;
  late DateTime now;

  setUp(() async {
    now = DateTime.utc(2026, 1, 1);
    auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      clock: () => now,
      biometricFn: () async => true,
    );
    await auth.init();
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

  test('failed attempts lock out even the correct PIN', () async {
    await auth.setPin('1111');
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.getFailedAttempts(), 1);
    expect(auth.lockoutDuration.inSeconds, 1);
    now = now.add(const Duration(seconds: 2));
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.lockoutDuration.inSeconds, 2);
    now = now.add(const Duration(seconds: 3));
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.lockoutDuration.inSeconds, 4);
    now = now.add(const Duration(seconds: 5));
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.lockoutDuration.inSeconds, 8);
    now = now.add(const Duration(seconds: 9));
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.getFailedAttempts(), 5);
    expect(auth.lockoutDuration.inSeconds, 900);
    expect(auth.isLocked, isTrue);
    expect(await auth.verifyPin('1111'), isFalse);
    expect(await auth.authenticateBiometric(), isTrue);
    now = now.add(const Duration(minutes: 15, seconds: 1));
    expect(auth.isLocked, isFalse);
    expect(await auth.verifyPin('1111'), isTrue);
    expect(auth.getFailedAttempts(), 0);
  });

  test('attempts during lockout do not increase the counter', () async {
    await auth.setPin('1111');
    for (var i = 0; i < 5; i++) {
      await auth.verifyPin('0000');
      if (i < 4) {
        now = now.add(auth.lockoutDuration + const Duration(milliseconds: 1));
      }
    }
    expect(auth.getFailedAttempts(), 5);
    expect(auth.isLocked, isTrue);
    expect(await auth.verifyPin('0000'), isFalse);
    expect(auth.getFailedAttempts(), 5);
  });
}
