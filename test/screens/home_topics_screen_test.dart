import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/screens/home_topics_screen.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('add topic opens dialog on first tap and saves', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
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
          home: const HomeTopicsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_topic_menu_item')));
    await tester.pump();
    expect(find.byKey(const Key('add_topic_dialog')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('add_topic_title')),
      'New topic',
    );
    await tester.tap(find.byKey(const Key('add_topic_save')));
    await tester.pump();
    await tester.runAsync(() async {
      expect(
        (await db.getAllTopics()).any((topic) => topic.title == 'New topic'),
        isTrue,
      );
    });
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Home shows the default diary topic', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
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
          home: const HomeTopicsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('My Diary'), findsWidgets);
    expect(find.text('Memo'), findsNothing);
    expect(find.text('Contacts'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
