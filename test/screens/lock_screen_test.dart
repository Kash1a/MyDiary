import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/screens/lock_screen.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/services/web_auth_service.dart';

import '../services/web_auth_service_test.dart' show TestPasskeys;

import 'package:provider/provider.dart';

void main() {
  testWidgets('passkey unlocks only after verification and PIN stays visible', (
    tester,
  ) async {
    final store = MemoryAuthStore();
    final platform = TestPasskeys();
    final auth = AuthService(
      store: store,
      passkeys: WebAuthService(store: store, platform: platform),
      pbkdf2Iterations: 1000,
    );
    await auth.setPin('1234');
    await auth.registerPasskey('1234');
    var unlocked = false;
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () => unlocked = true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pin_1')), findsOneWidget);
    platform.accepted = false;
    await tester.tap(find.byKey(const Key('unlock_passkey')));
    await tester.pumpAndSettle();
    expect(unlocked, isFalse);
    platform.accepted = true;
    await tester.tap(find.byKey(const Key('unlock_passkey')));
    await tester.pumpAndSettle();
    expect(unlocked, isTrue);
  });

  testWidgets('LockScreen keypad unlocks with correct PIN', (tester) async {
    final auth = AuthService(store: MemoryAuthStore(), pbkdf2Iterations: 1000);
    await auth.setPin('1234');
    var unlocked = false;
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () => unlocked = true),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('pin_1')));
    await tester.tap(find.byKey(const Key('pin_2')));
    await tester.tap(find.byKey(const Key('pin_3')));
    await tester.tap(find.byKey(const Key('pin_4')));
    await tester.pump();
    expect(unlocked, isFalse);
    expect(find.text('BIO'), findsNothing);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    expect(find.byKey(const Key('pin_enter')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pin_enter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(unlocked, isTrue);
  });

  testWidgets('6-digit PIN is not verified at 4 digits', (tester) async {
    final auth = AuthService(store: MemoryAuthStore(), pbkdf2Iterations: 1000);
    await auth.setPin('123456');
    var unlocked = false;
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () => unlocked = true),
        ),
      ),
    );
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.byKey(Key('pin_$d')));
    }
    await tester.pump();
    expect(unlocked, isFalse);
    await tester.tap(find.byKey(const Key('pin_5')));
    await tester.tap(find.byKey(const Key('pin_6')));
    await tester.pump();
    expect(unlocked, isFalse);
    await tester.tap(find.byKey(const Key('pin_enter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(unlocked, isTrue);
  });

  testWidgets('PIN keypad has backspace left, 0 center, enter right; no BIO text', (
    tester,
  ) async {
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      supportsBiometric: true,
      biometricFn: () async => false,
    );
    await auth.setPin('1234');
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('BIO'), findsNothing);
    expect(find.byKey(const Key('pin_del')), findsOneWidget);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    expect(find.byKey(const Key('pin_0')), findsOneWidget);
    expect(find.byKey(const Key('pin_enter')), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byKey(const Key('pin_bio')), findsOneWidget);
    expect(find.byIcon(Icons.fingerprint), findsOneWidget);
    expect(find.byKey(const Key('pin_dots')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pin_1')));
    await tester.tap(find.byKey(const Key('pin_enter')));
    await tester.pump();
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('hides biometric after 3 failures and asks for PIN', (tester) async {
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      supportsBiometric: true,
      biometricFn: () async => false,
    );
    await auth.setPin('1234');
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('pin_bio')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pin_bio')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pin_bio')));
    await tester.pump();
    expect(find.text('Use your PIN to unlock'), findsOneWidget);
    expect(find.byKey(const Key('pin_bio')), findsNothing);
  });

  testWidgets('wrong PIN five times shows lockout countdown', (tester) async {
    var now = DateTime.utc(2026, 1, 1);
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      clock: () => now,
    );
    await auth.setPin('1234');
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () {}),
        ),
      ),
    );
    Future<void> enterWrong() async {
      for (final d in ['0', '0', '0', '0']) {
        await tester.tap(find.byKey(Key('pin_$d')));
      }
      await tester.tap(find.byKey(const Key('pin_enter')));
      await tester.pump();
    }

    for (var i = 0; i < 5; i++) {
      await enterWrong();
    }
    expect(find.text('Try again in 10s'), findsOneWidget);
    expect(
      tester.widget<TextButton>(find.byKey(const Key('pin_1'))).onPressed,
      isNull,
    );
  });

  testWidgets('Forgot PIN uses device lock and clears PIN without wipe', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 1, 1);
    final store = MemoryAuthStore();
    await store.write('diary_keep', 'entry');
    final auth = AuthService(
      store: store,
      pbkdf2Iterations: 1000,
      clock: () => now,
      deviceSupportedFn: () async => true,
      deviceCredentialFn: () async => true,
    );
    await auth.setPin('1234');
    for (var round = 0; round < 3; round++) {
      for (var i = 0; i < 5; i++) {
        await auth.verifyPin('0000');
      }
      now = now.add(Duration(seconds: auth.lockoutDuration.inSeconds + 1));
    }
    expect(auth.lockoutRound, 3);
    var unlocked = false;
    var factoryReset = 0;
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(
            onUnlocked: () => unlocked = true,
            onFactoryReset: () async {
              factoryReset += 1;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('forgot_pin')), findsOneWidget);
    await tester.tap(find.byKey(const Key('forgot_pin')));
    await tester.pumpAndSettle();
    expect(unlocked, isTrue);
    expect(factoryReset, 0);
    expect(auth.lastDeviceAuthBiometricOnly, isFalse);
    expect(await auth.isPinSet(), isFalse);
    expect(auth.failedAttemptsInRound, 0);
    expect(auth.lockoutRound, 0);
    expect(await store.read('diary_keep'), 'entry');
  });

  testWidgets('Forgot PIN shows factory-reset fallback without device lock', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 1, 1);
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
      clock: () => now,
      deviceSupportedFn: () async => false,
    );
    await auth.setPin('1234');
    for (var round = 0; round < 3; round++) {
      for (var i = 0; i < 5; i++) {
        await auth.verifyPin('0000');
      }
      now = now.add(Duration(seconds: auth.lockoutDuration.inSeconds + 1));
    }
    var unlocked = false;
    var factoryReset = 0;
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(
            onUnlocked: () => unlocked = true,
            onFactoryReset: () async {
              factoryReset += 1;
              await auth.clearPin();
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('forgot_pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no_device_lock_dialog')), findsOneWidget);
    expect(find.text('No device lock'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('reset_app_confirm')), 'RESET');
    await tester.pump();
    await tester.tap(find.byKey(const Key('reset_app_submit')));
    await tester.pumpAndSettle();
    expect(factoryReset, 1);
    expect(unlocked, isTrue);
    expect(await auth.isPinSet(), isFalse);
  });
}
