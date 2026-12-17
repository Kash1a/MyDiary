import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/screens/set_pin_screen.dart';
import 'package:my_diary/screens/settings_screen.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('resolvePinMenu when PIN is not set', () {
    expect(
      resolvePinMenu(false, PinMenuChoice.create),
      PinMenuResult.create,
    );
    expect(
      resolvePinMenu(false, PinMenuChoice.change),
      PinMenuResult.noPin,
    );
    expect(
      resolvePinMenu(false, PinMenuChoice.remove),
      PinMenuResult.noPin,
    );
  });

  test('resolvePinMenu when PIN is set', () {
    expect(
      resolvePinMenu(true, PinMenuChoice.create),
      PinMenuResult.alreadySet,
    );
    expect(
      resolvePinMenu(true, PinMenuChoice.change),
      PinMenuResult.change,
    );
    expect(
      resolvePinMenu(true, PinMenuChoice.remove),
      PinMenuResult.remove,
    );
  });

  Widget wrap(AuthService auth, {Locale locale = const Locale('en')}) {
    return MultiProvider(
      providers: [
        Provider<AuthService>.value(value: auth),
        ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SettingsScreen(),
      ),
    );
  }

  Future<AuthService> auth({bool withPin = false}) async {
    SharedPreferences.setMockInitialValues({});
    final service = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 1000,
    );
    await service.init();
    if (withPin) await service.setPin('1234');
    return service;
  }

  Future<void> openPinMenu(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('pin_settings')), 300);
    await tester.tap(find.byKey(const Key('pin_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pin_action_create')), findsOneWidget);
    expect(find.byKey(const Key('pin_action_change')), findsOneWidget);
    expect(find.byKey(const Key('pin_action_remove')), findsOneWidget);
  }

  testWidgets('no PIN: create opens setup; change/remove show snackbar', (
    tester,
  ) async {
    final service = await auth();
    await tester.pumpWidget(wrap(service));
    await openPinMenu(tester);
    await tester.tap(find.byKey(const Key('pin_action_create')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('set_pin_field')), findsOneWidget);
    expect(find.byKey(const Key('pin_enter')), findsOneWidget);
    expect(find.byKey(const Key('confirm_pin_field')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openPinMenu(tester);
    await tester.tap(find.byKey(const Key('pin_action_change')));
    await tester.pumpAndSettle();
    expect(find.text('No PIN is currently set'), findsOneWidget);

    await openPinMenu(tester);
    await tester.tap(find.byKey(const Key('pin_action_remove')));
    await tester.pumpAndSettle();
    expect(find.text('No PIN is currently set'), findsWidgets);
  });

  testWidgets('has PIN: create snackbar; change/remove open verify flow', (
    tester,
  ) async {
    final service = await auth(withPin: true);
    await tester.pumpWidget(wrap(service));
    await openPinMenu(tester);
    await tester.tap(find.byKey(const Key('pin_action_create')));
    await tester.pumpAndSettle();
    expect(find.text('A PIN is already set'), findsOneWidget);

    await openPinMenu(tester);
    await tester.tap(find.byKey(const Key('pin_action_change')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('current_pin_field')), findsOneWidget);
    expect(find.byKey(const Key('set_pin_field')), findsNothing);
    expect(find.byKey(const Key('pin_enter')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openPinMenu(tester);
    await tester.tap(find.byKey(const Key('pin_action_remove')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('current_pin_field')), findsOneWidget);
    expect(find.byKey(const Key('set_pin_field')), findsNothing);
    expect(find.text('BIO'), findsNothing);
    expect(find.byKey(const Key('pin_enter')), findsOneWidget);
    expect(find.byKey(const Key('pin_bio')), findsNothing);
  });

  testWidgets('create PIN keypad: enter confirms, no BIO', (tester) async {
    final service = await auth();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthService>.value(value: service),
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SetPinScreen(),
        ),
      ),
    );
    expect(find.text('BIO'), findsNothing);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    expect(find.byKey(const Key('pin_enter')), findsOneWidget);
    expect(find.byKey(const Key('pin_bio')), findsNothing);
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.byKey(Key('pin_$d')));
    }
    await tester.tap(find.byKey(const Key('pin_enter')));
    await tester.pump();
    expect(find.byKey(const Key('confirm_pin_field')), findsOneWidget);
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.byKey(Key('pin_$d')));
    }
    await tester.tap(find.byKey(const Key('pin_enter')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(await service.isPinSet(), isTrue);
  });
}
