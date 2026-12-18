import 'dart:convert';
import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:pointycastle/export.dart';

import 'web_auth_service.dart';

abstract class AuthStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class MemoryAuthStore implements AuthStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

class SecureAuthStore implements AuthStore {
  SecureAuthStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class AuthService {
  AuthService({
    AuthStore? store,
    LocalAuthentication? localAuth,
    this.pbkdf2Iterations = 100000,
    DateTime Function()? clock,
    this.biometricFn,
    this.deviceCredentialFn,
    this.deviceSupportedFn,
    bool? supportsBiometric,
    WebAuthService? passkeys,
  }) : _store = store ?? SecureAuthStore(),
       _passkeys =
           passkeys ?? WebAuthService(store: store ?? SecureAuthStore()),
       _localAuth = kIsWeb ? null : (localAuth ?? LocalAuthentication()),
       _clock = clock ?? DateTime.now,
       supportsBiometric = supportsBiometric ?? !kIsWeb;

  static const _hashKey = 'pin_hash';
  static const _saltKey = 'pin_salt';
  static const _failKey = 'pin_fails';
  static const _lenKey = 'pin_len';
  static const _lastFailKey = 'pin_last_fail';
  static const _failsInRoundKey = 'pin_fails_in_round';
  static const _lockoutRoundKey = 'pin_lockout_round';
  static const _lockoutUntilKey = 'pin_lockout_until';
  static const maxBiometricFails = 3;
  static const failsPerRound = 5;

  final AuthStore _store;
  final WebAuthService _passkeys;
  bool get supportsPasskey => _passkeys.supported;
  Future<bool> hasPasskey() => _passkeys.hasCredential();
  Future<bool> registerPasskey(String pin) async {
    if (!await isPinSet() || !await verifyPin(pin)) return false;
    return _passkeys.register();
  }

  Future<bool> authenticatePasskey() async {
    if (!await isPinSet()) return false;
    final verified = await _passkeys.authenticate();
    if (verified) await resetFailedAttempts();
    return verified;
  }

  Future<void> removePasskey() => _passkeys.remove();

  final LocalAuthentication? _localAuth;
  final int pbkdf2Iterations;
  final DateTime Function() _clock;
  final Future<bool> Function()? biometricFn;
  final Future<bool> Function()? deviceCredentialFn;
  final Future<bool> Function()? deviceSupportedFn;
  final bool supportsBiometric;
  bool? lastDeviceAuthBiometricOnly;

  int _failedAttemptsInRound = 0;
  int _lockoutRound = 0;
  int? _lockoutUntilEpochMs;
  int _biometricFails = 0;
  int? _pinLength;
  final Set<_LockSuppressionToken> _lockSuppressionTokens = {};

  int get lockSuppressionCount => _lockSuppressionTokens.length;
  bool get isLockSuppressed => _lockSuppressionTokens.isNotEmpty;

  Future<T> runWithLockSuppressed<T>(
    Future<T> Function() action, {
    Duration suppressionDelay = const Duration(milliseconds: 650),
    Duration maxSuppressionDuration = const Duration(minutes: 5),
  }) async {
    final token = _LockSuppressionToken();
    _lockSuppressionTokens.add(token);
    token.expiry = Timer(maxSuppressionDuration, () {
      _lockSuppressionTokens.remove(token);
    });
    try {
      return await action();
    } finally {
      token.expiry?.cancel();
      if (suppressionDelay == Duration.zero) {
        _lockSuppressionTokens.remove(token);
      } else {
        unawaited(
          Future<void>.delayed(suppressionDelay, () {
            _lockSuppressionTokens.remove(token);
          }),
        );
      }
    }
  }

  Future<void> init() async {
    _pinLength = int.tryParse(await _store.read(_lenKey) ?? '');
    _failedAttemptsInRound =
        int.tryParse(await _store.read(_failsInRoundKey) ?? '') ??
        int.tryParse(await _store.read(_failKey) ?? '0') ??
        0;
    _lockoutRound =
        int.tryParse(await _store.read(_lockoutRoundKey) ?? '0') ?? 0;
    _lockoutUntilEpochMs = int.tryParse(
      await _store.read(_lockoutUntilKey) ?? '',
    );
  }

  int? get pinLength => _pinLength;

  Future<bool> isPinSet() async {
    final hash = await _store.read(_hashKey);
    return hash != null && hash.isNotEmpty;
  }

  Future<void> clearPin() async {
    await _store.delete(_hashKey);
    await _store.delete(_saltKey);
    await _store.delete(_lenKey);
    _pinLength = null;
    await resetFailedAttempts();
  }

  Future<bool> setPin(String pin) async {
    if (!_validPin(pin)) return false;
    final salt = _randomBytes(16);
    final hash = _pbkdf2(pin, salt);
    await _store.write(_saltKey, base64Encode(salt));
    await _store.write(_hashKey, base64Encode(hash));
    await _store.write(_lenKey, '${pin.length}');
    _pinLength = pin.length;
    await resetFailedAttempts();
    return true;
  }

  Future<bool> verifyPin(String pin) async {
    if (isLocked) return false;
    final saltB64 = await _store.read(_saltKey);
    final hashB64 = await _store.read(_hashKey);
    if (saltB64 == null || hashB64 == null) return false;
    final salt = base64Decode(saltB64);
    final expected = base64Decode(hashB64);
    final actual = _pbkdf2(pin, salt);
    final ok = _constEq(actual, expected);
    if (ok) {
      await resetFailedAttempts();
    } else {
      await recordFailedAttempt();
    }
    return ok;
  }

  Future<bool> isBiometricAvailable() async {
    if (!supportsBiometric || biometricLocked || isLocked) return false;
    if (biometricFn != null) return true;
    final localAuth = _localAuth;
    if (localAuth == null) return false;
    try {
      final enrolled = await localAuth.getAvailableBiometrics();
      if (enrolled.isNotEmpty) return true;
      return await localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    if (!supportsBiometric || biometricLocked || isLocked) return false;
    final bio = biometricFn;
    if (bio != null) {
      try {
        final ok = await bio();
        return await _finishBiometric(ok);
      } on LocalAuthException catch (e) {
        if (e.code == LocalAuthExceptionCode.temporaryLockout ||
            e.code == LocalAuthExceptionCode.biometricLockout) {
          _biometricFails = maxBiometricFails;
          return false;
        }
        return _finishBiometric(false);
      }
    }
    final localAuth = _localAuth;
    if (localAuth == null) return false;
    try {
      final ok = await localAuth.authenticate(
        localizedReason: 'Unlock My Diary',
        biometricOnly: true,
      );
      return await _finishBiometric(ok);
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.temporaryLockout ||
          e.code == LocalAuthExceptionCode.biometricLockout) {
        _biometricFails = maxBiometricFails;
        return false;
      }
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.userRequestedFallback ||
          e.code == LocalAuthExceptionCode.systemCanceled) {
        return false;
      }
      return _finishBiometric(false);
    } catch (_) {
      return _finishBiometric(false);
    }
  }

  Future<bool> _finishBiometric(bool ok) async {
    if (ok) {
      _biometricFails = 0;
      await resetFailedAttempts();
      return true;
    }
    _biometricFails += 1;
    return false;
  }

  int getFailedAttempts() => _failedAttemptsInRound;
  int get failedAttemptsInRound => _failedAttemptsInRound;
  int get lockoutRound => _lockoutRound;
  int? get lockoutUntilEpochMs => _lockoutUntilEpochMs;
  int get biometricFails => _biometricFails;
  bool get biometricLocked => _biometricFails >= maxBiometricFails;

  Future<void> recordFailedAttempt() async {
    if (isLocked) return;
    _failedAttemptsInRound += 1;
    if (_failedAttemptsInRound >= failsPerRound) {
      _failedAttemptsInRound = 0;
      _lockoutRound += 1;
      final seconds = lockoutSecondsForRound(_lockoutRound);
      _lockoutUntilEpochMs = _clock().millisecondsSinceEpoch + seconds * 1000;
    }
    await _persistLockout();
  }

  Future<void> resetFailedAttempts() async {
    _failedAttemptsInRound = 0;
    _lockoutRound = 0;
    _lockoutUntilEpochMs = null;
    _biometricFails = 0;
    await _store.write(_failKey, '0');
    await _store.delete(_lastFailKey);
    await _store.delete(_failsInRoundKey);
    await _store.delete(_lockoutRoundKey);
    await _store.delete(_lockoutUntilKey);
  }

  Future<void> _persistLockout() async {
    await _store.write(_failsInRoundKey, '$_failedAttemptsInRound');
    await _store.write(_lockoutRoundKey, '$_lockoutRound');
    await _store.write(_failKey, '$_failedAttemptsInRound');
    final until = _lockoutUntilEpochMs;
    if (until == null) {
      await _store.delete(_lockoutUntilKey);
    } else {
      await _store.write(_lockoutUntilKey, '$until');
    }
  }

  Duration get lockoutDuration {
    if (_lockoutUntilEpochMs == null) return Duration.zero;
    return Duration(seconds: lockoutSecondsForRound(_lockoutRound));
  }

  bool get isLocked => lockoutRemaining > Duration.zero;

  Duration get lockoutRemaining {
    final until = _lockoutUntilEpochMs;
    if (until == null) return Duration.zero;
    final rem = DateTime.fromMillisecondsSinceEpoch(until).difference(_clock());
    return rem.isNegative ? Duration.zero : rem;
  }

  static int lockoutSecondsForRound(int round) {
    if (round <= 0) return 0;
    if (round == 1) return 10;
    if (round == 2) return 30;
    if (round == 3) return 60;
    return 300;
  }

  Future<bool> isDeviceCredentialAvailable() async {
    final override = deviceSupportedFn;
    if (override != null) return override();
    if (kIsWeb) return false;
    final localAuth = _localAuth;
    if (localAuth == null) return false;
    try {
      return await localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateDeviceCredential({
    String localizedReason = 'Unlock My Diary',
  }) async {
    lastDeviceAuthBiometricOnly = false;
    final override = deviceCredentialFn;
    if (override != null) return override();
    final localAuth = _localAuth;
    if (localAuth == null) return false;
    try {
      return await localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> recoverForgottenPin() async {
    if (!await isDeviceCredentialAvailable()) return false;
    final ok = await authenticateDeviceCredential();
    if (!ok) return false;
    await clearPin();
    return true;
  }

  static bool _validPin(String pin) =>
      pin.length >= 4 && pin.length <= 6 && RegExp(r'^\d+$').hasMatch(pin);

  Uint8List _pbkdf2(String pin, Uint8List salt) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, pbkdf2Iterations, 32));
    return derivator.process(Uint8List.fromList(utf8.encode(pin)));
  }

  Uint8List _randomBytes(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List<int>.generate(n, (_) => r.nextInt(256)));
  }

  bool _constEq(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

class _LockSuppressionToken {
  Timer? expiry;
}
