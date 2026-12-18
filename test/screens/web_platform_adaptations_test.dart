import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/screens/lock_screen.dart';
import 'package:my_diary/screens/photo_viewer_screen.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'AuthService disables biometric when supportsBiometric is false',
    () async {
      final auth = AuthService(
        store: MemoryAuthStore(),
        pbkdf2Iterations: 100,
        supportsBiometric: false,
      );
      expect(auth.supportsBiometric, isFalse);
      expect(await auth.authenticateBiometric(), isFalse);
    },
  );

  testWidgets('LockScreen hides biometric key when unsupported', (
    tester,
  ) async {
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 100,
      supportsBiometric: false,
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
    expect(find.byKey(const Key('pin_bio')), findsNothing);
    expect(find.byKey(const Key('pin_0')), findsOneWidget);
  });

  testWidgets('LockScreen shows biometric key when supported', (tester) async {
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 100,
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
  });

  testWidgets('PhotoViewerScreen zooms bytes via InteractiveViewer', (
    tester,
  ) async {
    // 1x1 PNG
    const png = [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x02,
      0x00,
      0x00,
      0x00,
      0x90,
      0x77,
      0x53,
      0xDE,
      0x00,
      0x00,
      0x00,
      0x0C,
      0x49,
      0x44,
      0x41,
      0x54,
      0x08,
      0xD7,
      0x63,
      0xF8,
      0xCF,
      0xC0,
      0x00,
      0x00,
      0x00,
      0x03,
      0x00,
      0x01,
      0x00,
      0x05,
      0xFE,
      0xD4,
      0xEF,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ];
    await tester.pumpWidget(
      MaterialApp(home: PhotoViewerScreen(imageBytes: Uint8List.fromList(png))),
    );
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('LockScreen can show forgot PIN without lockout', (tester) async {
    final auth = AuthService(
      store: MemoryAuthStore(),
      pbkdf2Iterations: 100,
      supportsBiometric: false,
      deviceSupportedFn: () async => false,
    );
    await auth.setPin('1234');
    await tester.pumpWidget(
      Provider<AuthService>.value(
        value: auth,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: LockScreen(onUnlocked: () {}, showForgotPin: true),
        ),
      ),
    );
    expect(find.byKey(const Key('forgot_pin')), findsOneWidget);
    await tester.tap(find.byKey(const Key('forgot_pin')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no_device_lock_dialog')), findsOneWidget);
  });
}
