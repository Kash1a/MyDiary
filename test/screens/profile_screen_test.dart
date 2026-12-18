import 'dart:io';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_diary/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/user_profile.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/screens/profile_screen.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/avatar_picker.dart';
import 'package:my_diary/widgets/banner_picker.dart';
import 'package:provider/provider.dart';

class FakePicker extends ImagePicker {
  FakePicker(this.path);
  final String path;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => XFile(path);
}

void main() {
  late DatabaseService db;

  setUp(() async {
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    await db.saveProfile(
      const UserProfile(name: 'Old', themeId: 'taki_sky', language: 'vi'),
    );
  });

  tearDown(() => db.dispose());

  testWidgets(
    'selected profile images are displayed and persist after reopening',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync('profile_test');
      addTearDown(() async {
        try {
          await dir.delete(recursive: true);
        } on PathAccessException {
          // Windows can hold FileImage handles until the test process exits.
        }
      });
      final source = File('${dir.path}/picked.png');
      source.writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/aWQAAAAASUVORK5CYII=',
        ),
      );
      final storage = StorageService(documentsDir: dir);
      Widget screen() => MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: ProfileScreen(
            storage: storage,
            picker: FakePicker(source.path),
          ),
        ),
      );
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        tester.widget<AvatarPicker>(find.byType(AvatarPicker)).onGallery!();
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.ensureVisible(find.byKey(const Key('banner_camera')));
      await tester.runAsync(() async {
        tester.widget<BannerPicker>(find.byType(BannerPicker)).onCamera!();
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AvatarPicker),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BannerPicker),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Lưu'));
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      final profile = await db.getProfile();
      expect(profile.avatar, startsWith('images/'));
      expect(profile.bannerBg, startsWith('images/'));
      expect(File('${dir.path}/${profile.avatar}').existsSync(), isTrue);
      expect(File('${dir.path}/${profile.bannerBg}').existsSync(), isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AvatarPicker),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BannerPicker),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(seconds: 1));
      });
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      imageCache.clear();
      imageCache.clearLiveImages();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
    },
  );

  testWidgets('Profile editor loads and saves name', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
    expect(find.byType(AvatarPicker), findsOneWidget);
    expect(find.byType(BannerPicker), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile_name')), 'New Name');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect((await db.getProfile()).name, 'New Name');
  });
}
