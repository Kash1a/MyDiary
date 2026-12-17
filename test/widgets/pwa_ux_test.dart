import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/offline_indicator.dart';
import 'package:my_diary/widgets/pwa_install_banner.dart';
import 'package:provider/provider.dart';

void main() {
  test('PwaUxState starts online and not installable', () {
    final ux = PwaUxState();
    expect(ux.online, isTrue);
    expect(ux.canInstall, isFalse);
    expect(ux.installed, isFalse);
  });

  test(
    'beforeinstallprompt enables install until dismissed or accepted',
    () async {
      var prompted = 0;
      final ux = PwaUxState(
        onPrompt: () async {
          prompted++;
          return true;
        },
      );
      ux.onBeforeInstallPrompt();
      expect(ux.canInstall, isTrue);
      await ux.install();
      expect(prompted, 1);
      expect(ux.canInstall, isFalse);
      expect(ux.installed, isTrue);
    },
  );

  test('dismiss hides install banner without installing', () {
    final ux = PwaUxState();
    ux.onBeforeInstallPrompt();
    ux.dismissInstall();
    expect(ux.canInstall, isFalse);
    expect(ux.installed, isFalse);
  });

  test('offline and online events update flag', () {
    final ux = PwaUxState();
    ux.setOnline(false);
    expect(ux.online, isFalse);
    ux.setOnline(true);
    expect(ux.online, isTrue);
  });

  testWidgets('PWAInstallBanner shows Install and hides after tap', (
    tester,
  ) async {
    final ux = PwaUxState(onPrompt: () async => true);
    ux.onBeforeInstallPrompt();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: ux,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PWAInstallBanner()),
        ),
      ),
    );
    expect(find.text('Install'), findsOneWidget);
    await tester.tap(find.text('Install'));
    await tester.pump();
    expect(find.text('Install'), findsNothing);
  });

  testWidgets('OfflineIndicator shows message when offline', (tester) async {
    final ux = PwaUxState()..setOnline(false);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: ux,
        child: MaterialApp(
          theme: AppTheme().lightTheme,
          home: const Scaffold(body: OfflineIndicator()),
        ),
      ),
    );
    expect(find.text("You're offline. Changes saved locally."), findsOneWidget);
    ux.setOnline(true);
    await tester.pump();
    expect(find.text("You're offline. Changes saved locally."), findsNothing);
  });
}
