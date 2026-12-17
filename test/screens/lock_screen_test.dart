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
    await tester.pump(const Duration(milliseconds: 50));
    expect(unlocked, isTrue);
  });
}
