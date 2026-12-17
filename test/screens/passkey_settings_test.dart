import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/screens/settings_screen.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/services/web_auth_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/web_auth_service_test.dart' show TestPasskeys;

void main() {
  testWidgets('Settings enrolls Passkey only after PIN confirmation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = MemoryAuthStore();
    final auth = AuthService(
      store: store,
      passkeys: WebAuthService(store: store, platform: TestPasskeys()),
      pbkdf2Iterations: 1000,
    );
    await auth.setPin('1234');
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthService>.value(value: auth),
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('register_passkey')),
      300,
    );
    await tester.tap(find.byKey(const Key('register_passkey')));
    await tester.pumpAndSettle();
    expect(await auth.hasPasskey(), isFalse);
    await tester.enterText(find.byKey(const Key('passkey_pin')), '1234');
    await tester.tap(find.byKey(const Key('confirm_passkey')));
    await tester.pumpAndSettle();
    expect(await auth.hasPasskey(), isTrue);
  });
}
