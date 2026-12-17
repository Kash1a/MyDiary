import 'dart:convert';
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
  final bool supportsBiometric;

  int _failedAttempts = 0;
  DateTime? _lastFailAt;
  int? _pinLength;

  Future<void> init() async {
    _failedAttempts = int.tryParse(await _store.read(_failKey) ?? '0') ?? 0;
    _pinLength = int.tryParse(await _store.read(_lenKey) ?? '');
    final lastMs = int.tryParse(await _store.read(_lastFailKey) ?? '');
    if (lastMs != null) {
      _lastFailAt = DateTime.fromMillisecondsSinceEpoch(lastMs);
    }
  }

  int? get pinLength => _pinLength;

  Future<bool> isPinSet() async {
    final hash = await _store.read(_hashKey);
    return hash != null && hash.isNotEmpty;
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

  Future<bool> authenticateBiometric() async {
    if (!supportsBiometric) return false;
    final bio = biometricFn;
    if (bio != null) return bio();
    final localAuth = _localAuth;
    if (localAuth == null) return false;
    try {
      return await localAuth.authenticate(
        localizedReason: 'Unlock My Diary',
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }

  int getFailedAttempts() => _failedAttempts;

  Future<void> recordFailedAttempt() async {
    _failedAttempts += 1;
    _lastFailAt = _clock();
    await _store.write(_failKey, '$_failedAttempts');
    await _store.write(_lastFailKey, '${_lastFailAt!.millisecondsSinceEpoch}');
  }

  Future<void> resetFailedAttempts() async {
    _failedAttempts = 0;
    _lastFailAt = null;
    await _store.write(_failKey, '0');
    await _store.delete(_lastFailKey);
  }

  Duration get lockoutDuration {
    if (_failedAttempts <= 0) return Duration.zero;
    return Duration(seconds: _backoffSeconds(_failedAttempts));
  }

  bool get isLocked => lockoutRemaining > Duration.zero;

  Duration get lockoutRemaining {
    if (_failedAttempts <= 0 || _lastFailAt == null) return Duration.zero;
    final until = _lastFailAt!.add(lockoutDuration);
    final rem = until.difference(_clock());
    return rem.isNegative ? Duration.zero : rem;
  }

  static int _backoffSeconds(int fails) {
    if (fails <= 0) return 0;
    if (fails >= 5) return 900;
    return 1 << (fails - 1);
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
