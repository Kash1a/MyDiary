import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/app_lock_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppLockGuard.resetForTest();
  });

  test('consumes a valid startup bypass exactly once', () async {
    await AppLockGuard.runSuppressed(() async {});

    expect(await AppLockGuard.consumeStartupBypassIfValid(), isTrue);
    expect(await AppLockGuard.consumeStartupBypassIfValid(), isFalse);
  });

  test(
    'suppression is shared across service instances and survives picker race',
    () async {
      final completer = Completer<void>();
      final action = AppLockGuard.runSuppressed(() => completer.future);

      expect(AppLockGuard.isSuppressed, isTrue);
      AppLockGuard.markBackgroundWhileSuppressed();
      completer.complete();
      await action;

      expect(AppLockGuard.isSuppressed, isTrue);
      AppLockGuard.onResumed();
      expect(AppLockGuard.isSuppressed, isTrue);
    },
  );

  test('normal background is not suppressed after grace expires', () async {
    expect(AppLockGuard.isSuppressed, isFalse);
    AppLockGuard.markBackgroundWhileSuppressed();
    expect(AppLockGuard.isSuppressed, isFalse);
  });
}
