import 'package:drift/native.dart';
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
