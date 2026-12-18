import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/ios_home_banner.dart';
import 'package:my_diary/widgets/web_app_frame.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppScrollBehavior includes mouse and trackpad drag', () {
    const behavior = AppScrollBehavior();
    expect(behavior.dragDevices, contains(PointerDeviceKind.mouse));
    expect(behavior.dragDevices, contains(PointerDeviceKind.trackpad));
    expect(behavior.dragDevices, contains(PointerDeviceKind.touch));
    expect(behavior.dragDevices, contains(PointerDeviceKind.stylus));
  });

  test('input font size is unchanged on VM (not web)', () {
    expect(AppTheme.inputFontSize(14), 14);
    expect(AppTheme.inputFontSize(16), 16);
  });

  testWidgets('WebAppFrame stays full width on VM', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: Size(1200, 800)),
          child: WebAppFrame(child: SizedBox(key: Key('inner'), width: 10)),
        ),
      ),
    );
    expect(find.byKey(const Key('inner')), findsOneWidget);
  });

  testWidgets('IosHomeBanner can be forced and dismissed', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: IosHomeBanner(forceVisible: true, prefs: prefs)),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('ios_home_banner_close')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ios_home_banner_close')));
    await tester.pump();
    expect(find.byKey(const Key('ios_home_banner_close')), findsNothing);
    expect(prefs.getBool(iosHomeBannerDismissedKey), isTrue);
  });
}
