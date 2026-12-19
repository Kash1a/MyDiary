import 'dart:async';

import '../platform/picker_bypass_storage.dart';

/// Global lock suppression shared by every picker and lifecycle observer.
class AppLockGuard {
  AppLockGuard._();

  static const _bypassDuration = Duration(minutes: 3);
  static const _graceDuration = Duration(seconds: 3);
  static int _activeCount = 0;
  static bool _didBackgroundWhileSuppressed = false;
  static DateTime? _graceUntil;
  static Timer? _cleanupTimer;
  static bool get isActive => _activeCount > 0;
  static int get activeCount => _activeCount;

  static bool get isSuppressed {
    final graceActive =
        _graceUntil != null && DateTime.now().isBefore(_graceUntil!);
    return _activeCount > 0 || _didBackgroundWhileSuppressed || graceActive;
  }

  static Future<T> runSuppressed<T>(Future<T> Function() action) async {
    _activeCount++;
    final persisted = await _writeBypassSafely();
    try {
      return await action();
    } finally {
      _activeCount = (_activeCount - 1).clamp(0, 999);
      _graceUntil = DateTime.now().add(_graceDuration);
      if (persisted) _scheduleBypassClear();
    }
  }

  static Future<bool> consumeStartupBypassIfValid() async {
    final raw = await _readBypassSafely();
    final until = int.tryParse(raw ?? '');
    final valid =
        until != null &&
        DateTime.now().isBefore(DateTime.fromMillisecondsSinceEpoch(until));
    if (raw != null) await _clearBypassSafely();
    return valid;
  }

  static void markBackgroundWhileSuppressed() {
    if (isSuppressed) _didBackgroundWhileSuppressed = true;
  }

  static void onResumed() {
    if (_activeCount != 0) return;
    _didBackgroundWhileSuppressed = false;
    _graceUntil = DateTime.now().add(_graceDuration);
    _scheduleBypassClear();
  }

  static void _scheduleBypassClear() {
    _cleanupTimer?.cancel();
    final delay = _graceUntil == null
        ? Duration.zero
        : _graceUntil!.difference(DateTime.now());
    _cleanupTimer = Timer(delay.isNegative ? Duration.zero : delay, () async {
      _cleanupTimer = null;
      if (_activeCount == 0 &&
          (_graceUntil == null || !DateTime.now().isBefore(_graceUntil!))) {
        await _clearBypassSafely();
      }
    });
  }

  static Future<String?> _readBypassSafely() async {
    try {
      return await readPickerBypassUntil();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _writeBypassSafely() async {
    try {
      return await writePickerBypassUntil(
        DateTime.now().add(_bypassDuration),
      );
    } catch (_) {
      return false;
    }
  }

  static Future<void> _clearBypassSafely() async {
    try {
      await clearPickerBypassUntil();
    } catch (_) {}
  }

  static Future<void> resetForTest() async {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    _activeCount = 0;
    _didBackgroundWhileSuppressed = false;
    _graceUntil = null;
    await _clearBypassSafely();
  }
}
