import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/screens/oobe_screen.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DatabaseService db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
  });

  tearDown(() => db.dispose());

  Widget wrap(Widget child) => MultiProvider(
    providers: [
      ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
      ChangeNotifierProvider<DatabaseService>.value(value: db),
    ],
    child: MaterialApp(
      locale: const Locale('vi'),
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: child,
    ),
  );

  testWidgets('OOBE shows welcome and theme step', (tester) async {
    await tester.pumpWidget(wrap(const OobeScreen()));
    expect(find.textContaining('Chào mừng'), findsOneWidget);
    expect(find.text('Bầu trời'), findsOneWidget);
    expect(find.text('Tiếp tục'), findsOneWidget);
  });

  testWidgets('OOBE requires name on profile step before complete', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const OobeScreen()));
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('oobe_name')), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const Key('oobe_name')), 'Hana');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Hoàn tất'))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('OOBE complete writes profile and oobe flag', (tester) async {
    await tester.pumpWidget(wrap(const OobeScreen()));
    await tester.tap(find.text('San hô'));
    await tester.pump();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('oobe_name')), 'Hana');
    await tester.pump();
    await tester.tap(find.text('Hoàn tất'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final profile = await db.getProfile();
    expect(profile.name, 'Hana');
    expect(profile.themeId, 'mitsuha_coral');
    final sp = await SharedPreferences.getInstance();
    expect(sp.getBool('oobe_complete'), isTrue);
    final topic = (await db.getAllTopics()).single;
    expect(topic.type, TopicType.diary);
    expect(topic.title, 'My Diary');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
