import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/screens/calendar_tab.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/calendar_day_marker.dart';
import 'package:my_diary/widgets/page_curl_effect.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_diary/screens/settings_screen.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:provider/provider.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('month swipe fades and Reduce Motion disables transition', (
    tester,
  ) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final theme = AppTheme();
    final topic = (await db.getAllTopics()).firstWhere(
      (t) => t.type == TopicType.diary,
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: theme),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(body: CalendarTab(topic: topic)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final now = DateTime.now();
    String label(DateTime date) => DateFormat.yMMMM('en').format(date);
    await tester.drag(
      find.byKey(const Key('calendar_grid')),
      const Offset(-400, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(label(DateTime(now.year, now.month + 1))), findsOneWidget);
    expect(find.byType(FadeTransition), findsWidgets);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('calendar_grid')), findsOneWidget);
    await theme.setReduceMotion(true);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(PageCurlEffect), findsNothing);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(label(DateTime(now.year, now.month))), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Settings exposes a persisted Reduce Motion switch', (
    tester,
  ) async {
    final theme = AppTheme();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppTheme>.value(
        value: theme,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    final toggle = find.byKey(const Key('reduce_motion'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(theme.reduceMotion, isTrue);
    final reloaded = AppTheme();
    await reloaded.loadFromPrefs();
    expect(reloaded.reduceMotion, isTrue);
  });

  testWidgets('current month selects only today with a solid primary circle', (
    tester,
  ) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(db.getAllTopics))!
        .firstWhere((t) => t.type == TopicType.diary);
    final now = DateTime.now();
    final entryDay = now.day == 1 ? 2 : 1;
    await tester.runAsync(
      () => db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(now.year, now.month, entryDay),
          updatedAt: DateTime(now.year, now.month, entryDay),
          title: 'Other day',
          mood: Mood.neutral,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [],
        ),
      ),
    );
    final theme = AppTheme();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: theme),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          theme: theme.lightTheme,
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: CalendarTab(
              topic: topic,
              initialMonth: DateTime(now.year, now.month),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final selected = find.byType(CalendarDayMarker);
    expect(selected, findsOneWidget);
    final cell = find
        .ancestor(of: selected, matching: find.byType(InkWell))
        .first;
    expect(
      find.descendant(of: cell, matching: find.text('${now.day}')),
      findsOneWidget,
    );
    expect(
      tester.widget<CalendarDayMarker>(selected).color,
      theme.lightTheme.colorScheme.primary,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Calendar tab marks days with entries', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type == TopicType.diary);
    await tester.runAsync(
      () => db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2020, 12, 11, 16, 21),
          updatedAt: DateTime(2020, 12, 11, 16, 21),
          title: 'Marked',
          mood: Mood.neutral,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'x'),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: CalendarTab(topic: topic, initialMonth: DateTime(2020, 12)),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('calendar_grid')), findsOneWidget);
    final day = find
        .ancestor(of: find.text('11'), matching: find.byType(InkWell))
        .first;
    final dots = find.descendant(
      of: day,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints?.maxWidth == 4 &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
      ),
    );
    expect(dots, findsOneWidget);
    expect(find.byType(CalendarDayMarker), findsNothing);
    expect(find.text('Pick a day'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDayMarker), findsNothing);
    expect(find.text('Pick a day'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
