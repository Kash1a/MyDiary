import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/offline_indicator.dart';
import 'package:my_diary/widgets/pwa_install_banner.dart';
import 'package:provider/provider.dart';

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('theme tokens meet 4.5:1 contrast for body text', () {
    expect(_contrast(AppTheme.textPrimary, AppTheme.surface), greaterThan(4.5));
    expect(_contrast(AppTheme.takiSkyAccent, Colors.white), greaterThan(3.0));
  });

  test('index.html has viewport-fit cover for PWA a11y', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains('viewport-fit=cover'));
    expect(html, contains('width=device-width'));
  });

  testWidgets('install banner exposes semantics label', (tester) async {
    final ux = PwaUxState()..onBeforeInstallPrompt();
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
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Install My Diary',
      ),
      findsOneWidget,
    );
  });

  testWidgets('offline banner exposes semantics live region', (tester) async {
    final ux = PwaUxState()..setOnline(false);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: ux,
        child: const MaterialApp(home: Scaffold(body: OfflineIndicator())),
      ),
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label == "You're offline. Changes saved locally.",
      ),
      findsOneWidget,
    );
  });
}
