import 'dart:async';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/main.dart';
import 'package:my_diary/models/appearance_config.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/widgets/diary_card.dart';
import 'package:my_diary/widgets/appearance_background.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/screens/calendar_tab.dart';
import 'package:my_diary/screens/topic_diary_screen.dart';
import 'package:my_diary/screens/diary_viewer_screen.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/services/context_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingDatabase extends DatabaseService {
  _CountingDatabase()
    : super(database: AppDatabase.withExecutor(NativeDatabase.memory()));
  int entryStreams = 0;
  int topicStreams = 0;
  @override
  Stream<List<DiaryEntry>> watchDiaryEntries(String topicId) {
    entryStreams++;
    return super.watchDiaryEntries(topicId);
  }

  @override
  Stream<List<Topic>> watchTopics() {
    topicStreams++;
    return super.watchTopics();
  }
}

class _DeleteTrackingDatabase extends DatabaseService {
  _DeleteTrackingDatabase()
    : super(database: AppDatabase.withExecutor(NativeDatabase.memory()));

  final deleteFinished = Completer<void>();

  @override
  Future<void> deleteDiaryTopic(String id) async {
    try {
      await super.deleteDiaryTopic(id);
    } finally {
      deleteFinished.complete();
    }
  }
}

class _NoDiaryDatabase extends DatabaseService {
  _NoDiaryDatabase()
    : super(database: AppDatabase.withExecutor(NativeDatabase.memory()));
  @override
  Future<List<Topic>> getAllTopics() async => [];
}

class _FailingDatabase extends DatabaseService {
  _FailingDatabase()
    : super(database: AppDatabase.withExecutor(NativeDatabase.memory()));
  @override
  Stream<List<DiaryEntry>> watchDiaryEntries(String topicId) =>
      Stream.error(StateError('test stream failure'));
}

class _StateProbe extends StatefulWidget {
  const _StateProbe();

  @override
  State<_StateProbe> createState() => _StateProbeState();
}

class _StateProbeState extends State<_StateProbe> {
  int count = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => count++),
    child: Text('count: $count'),
  );
}

void main() {
  testWidgets('long press renames the current notebook', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    await tester.runAsync(db.init);
    final topic = (await tester.runAsync(db.getAllTopics))!.first;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('My Diary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Renamed');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(db.getAllTopics))!.first.title, 'Renamed');
    await tester.tap(find.text('Renamed').last);
    await tester.pumpAndSettle();
    expect(find.text('Renamed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('saved menu filters bookmarked entries across notebooks', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    await tester.runAsync(db.init);
    final topic = (await tester.runAsync(db.getAllTopics))!.first;
    await tester.runAsync(() async {
      await db.insertDiaryEntry(
        DiaryEntry(
          id: 'plain',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 2),
          updatedAt: DateTime(2026, 1, 2),
          title: 'Plain entry',
          mood: Mood.neutral,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'plain'),
          ],
        ),
      );
      await db.insertDiaryEntry(
        DiaryEntry(
          id: 'saved',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 3),
          updatedAt: DateTime(2026, 1, 3),
          title: 'Saved memory',
          mood: Mood.happy,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'kept'),
          ],
          isBookmarked: true,
        ),
      );
    });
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
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Plain entry'), findsOneWidget);
    expect(find.text('Saved memory'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved_bookmarks_menu_item')), findsOneWidget);
    await tester.tap(find.byKey(const Key('saved_bookmarks_menu_item')));
    await tester.pumpAndSettle();
    expect(find.text('Saved memory'), findsOneWidget);
    expect(find.text('Plain entry'), findsNothing);
    expect(find.text('Đã lưu'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets(
    'deleting current notebook removes its entries and selects another',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = _DeleteTrackingDatabase();
      addTearDown(db.dispose);
      await tester.runAsync(db.init);
      final topic = (await tester.runAsync(db.getAllTopics))!.first;
      final other = topic.copyWith(
        id: 'other',
        title: 'Other notebook',
        sortOrder: 1,
      );
      await tester.runAsync(() async {
        await db.upsertTopic(other);
        await db.insertDiaryEntry(
          DiaryEntry(
            id: 'entry',
            topicId: topic.id,
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
            title: 'Entry to delete',
            mood: Mood.neutral,
            weather: const Weather(
              condition: WeatherCondition.sunny,
              source: WeatherSource.manual,
            ),
            location: const Location(name: ''),
            blocks: const [
              DiaryBlock(position: 0, type: BlockType.text, content: 'text'),
            ],
          ),
        );
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
            ChangeNotifierProvider<DatabaseService>.value(value: db),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            home: TopicDiaryScreen(topic: topic),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('My Diary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('1 diary entry'), findsOneWidget);
      expect(
        find.text('Deleting this notebook also deletes all entries inside it.'),
        findsOneWidget,
      );
      final deleteIcon = tester.widget<Icon>(find.byIcon(Icons.delete_outline));
      expect(
        deleteIcon.color,
        Theme.of(tester.element(find.byIcon(Icons.delete_outline)))
            .colorScheme
            .error,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await tester.runAsync(db.getAllTopics))!.length, 2);
      await tester.longPress(find.text('My Diary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      for (var i = 0; i < 100 && !db.deleteFinished.isCompleted; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
      }
      expect(db.deleteFinished.isCompleted, isTrue);
      await tester.pumpAndSettle();
      expect((await tester.runAsync(db.getAllTopics))!.map((t) => t.id), [
        'other',
      ]);
      expect(await tester.runAsync(() => db.getDiaryEntry('entry')), isNull);
      expect(find.text('Other notebook'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('the only notebook cannot be deleted', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    await tester.runAsync(db.init);
    final topic = (await tester.runAsync(db.getAllTopics))!.first;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.longPress(find.text('My Diary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final delete = tester.widget<SimpleDialogOption>(
      find.ancestor(
        of: find.text('Delete'),
        matching: find.byType(SimpleDialogOption),
      ),
    );
    expect(delete.onPressed, isNull);
    expect((await tester.runAsync(db.getAllTopics))!.length, 1);
    Navigator.of(tester.element(find.byType(SimpleDialog))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SimpleDialog), findsNothing);
    Navigator.of(tester.element(find.text('My Diary'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('missing diary topic does not load forever', (tester) async {
    final db = _NoDiaryDatabase();
    addTearDown(db.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: const DiaryHomeScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Unable to load a diary topic'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('stream error is visible in the timeline', (tester) async {
    final db = _FailingDatabase();
    addTearDown(db.dispose);
    final theme = AppTheme();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: theme),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(
            topic: const Topic(
              id: 'diary',
              title: 'Diary',
              subtitle: '',
              color: '#000000',
              type: TopicType.diary,
              sortOrder: 0,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Unable to load diary entries'), findsOneWidget);
  });

  testWidgets('background preserves child state when brightness changes', (
    tester,
  ) async {
    final theme = AppTheme();
    Widget app(ThemeData data) => ChangeNotifierProvider<AppTheme>.value(
      value: theme,
      child: MaterialApp(
        home: Theme(
          data: data,
          child: const Scaffold(
            body: AppearanceBackground(
              useDarkThemeBackground: true,
              child: _StateProbe(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(theme.lightTheme));
    await tester.tap(find.text('count: 0'));
    await tester.pump();
    await tester.pumpWidget(app(theme.darkTheme));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('count: 1'), findsOneWidget);
  });
  for (final (locale, monthName, brightness) in [
    (const Locale('vi'), 'Tháng 12', Brightness.light),
    (const Locale('en'), 'December', Brightness.light),
    (const Locale('ja'), '12月', Brightness.light),
    (const Locale('en'), 'December', Brightness.dark),
  ]) {
    testWidgets('timeline displays stored entry in $locale and $brightness', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final db = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      addTearDown(db.dispose);
      late Topic topic;
      await tester.runAsync(() async {
        await db.init();
        topic = (await db.getAllTopics()).firstWhere(
          (t) => t.type == TopicType.diary,
        );
        await db.insertDiaryEntry(
          DiaryEntry(
            id: '',
            topicId: topic.id,
            createdAt: DateTime(2026, 12, 11, 16, 21),
            updatedAt: DateTime(2026, 12, 11, 16, 21),
            title: 'Coding diary',
            mood: Mood.happy,
            weather: const Weather(
              condition: WeatherCondition.rainy,
              source: WeatherSource.manual,
            ),
            location: const Location(name: 'Hanoi'),
            blocks: const [
              DiaryBlock(
                position: 0,
                type: BlockType.text,
                content: 'Work today',
              ),
            ],
          ),
        );
      });
      final theme = AppTheme();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppTheme>.value(value: theme),
            ChangeNotifierProvider<DatabaseService>.value(value: db),
          ],
          child: MaterialApp(
            theme: brightness == Brightness.dark
                ? theme.darkTheme
                : theme.lightTheme,
            locale: locale,
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            home: TopicDiaryScreen(topic: topic),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text(monthName), findsOneWidget);
      expect(find.text('2026'), findsOneWidget);
      expect(find.byType(DiaryCard), findsOneWidget);
      expect(find.text('Coding diary'), findsOneWidget);
      expect(find.text('Work today'), findsOneWidget);
      expect(find.text('16:21'), findsOneWidget);
      expect(find.byIcon(Icons.grain_outlined), findsOneWidget);
      expect(find.byIcon(Icons.place_outlined), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }

  testWidgets('empty timeline opens calendar for the current month', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    await tester.runAsync(() => db.init());
    final topic = (await tester.runAsync(db.getAllTopics))!
        .firstWhere((t) => t.type == TopicType.diary);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('No diary entries yet'), findsOneWidget);
    expect(find.text('${DateTime.now().year}'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarTab), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('empty timeline is visible in $brightness', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      addTearDown(db.dispose);
      await tester.runAsync(() => db.init());
      final topic = (await tester.runAsync(db.getAllTopics))!
          .firstWhere((t) => t.type == TopicType.diary);
      final theme = AppTheme();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppTheme>.value(value: theme),
            ChangeNotifierProvider<DatabaseService>.value(value: db),
          ],
          child: MaterialApp(
            theme: brightness == Brightness.dark
                ? theme.darkTheme
                : theme.lightTheme,
            locale: const Locale('en'),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            home: TopicDiaryScreen(topic: topic),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.text('No diary entries yet'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  }

  testWidgets('dark timeline keeps preset backgrounds and card readable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    late Topic topic;
    await tester.runAsync(() async {
      await db.init();
      topic = (await db.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      await db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2026, 12, 11),
          updatedAt: DateTime(2026, 12, 11),
          title: 'Dark card',
          mood: Mood.neutral,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [
            DiaryBlock(
              position: 0,
              type: BlockType.text,
              content: 'Dark excerpt',
            ),
          ],
        ),
      );
    });
    final appTheme = AppTheme();
    for (final type in [
      BackgroundType.theme,
      BackgroundType.solid,
      BackgroundType.gradient,
      BackgroundType.image,
    ]) {
      appTheme.appearance = AppearanceConfig(
        background: BackgroundConfig(type: type, overlayOpacity: 0),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppTheme>.value(value: appTheme),
            ChangeNotifierProvider<DatabaseService>.value(value: db),
          ],
          child: RepaintBoundary(
            key: const Key('timeline_capture'),
            child: MaterialApp(
              theme: appTheme.darkTheme,
              locale: const Locale('en'),
              localizationsDelegates: L10n.localizationsDelegates,
              supportedLocales: L10n.supportedLocales,
              home: TopicDiaryScreen(topic: topic),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final card = find.byType(DiaryCard);
      expect(card, findsOneWidget);
      final material = tester.widget<Material>(
        find.descendant(of: card, matching: find.byType(Material)).first,
      );
      final text = tester.widget<Text>(find.text('Dark card'));
      expect(text.style!.color!.computeLuminance(), greaterThan(0.5));
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('timeline_capture')),
      );
      final image = await tester.runAsync(() => boundary.toImage());
      final bytes = (await tester.runAsync(
        () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      Color pixel(int x, int y) {
        final offset = (y * image!.width + x) * 4;
        return Color.fromARGB(
          bytes.getUint8(offset + 3),
          bytes.getUint8(offset),
          bytes.getUint8(offset + 1),
          bytes.getUint8(offset + 2),
        );
      }

      expect(pixel(5, 5).computeLuminance(), lessThan(0.15));
      final cardRect = tester.getRect(card);
      expect(
        pixel(
          (cardRect.left + 25).toInt(),
          (cardRect.top + 15).toInt(),
        ).computeLuminance(),
        lessThan(0.2),
      );
      expect(material.color, isNotNull);
      image!.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
  testWidgets(
    'reduce motion preserves timeline and background future across settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({'oobe_complete': true});
      final db = _CountingDatabase();
      await tester.runAsync(() => db.init());
      addTearDown(db.dispose);
      final theme = AppTheme()..mode = ThemeMode.light;
      theme.appearance = const AppearanceConfig(
        background: BackgroundConfig(
          type: BackgroundType.image,
          imagePath: 'images/missing.png',
        ),
      );
      await tester.pumpWidget(
        MyApp(
          db: db,
          theme: theme,
          oobeComplete: true,
          auth: AuthService(store: MemoryAuthStore()),
        ),
      );
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final timeline = tester.state(find.byType(TopicDiaryScreen));
      final future = tester
          .widget<FutureBuilder>(
            find
                .descendant(
                  of: find.byType(AppearanceBackground),
                  matching: find.byWidgetPredicate(
                    (widget) => widget is FutureBuilder,
                  ),
                )
                .first,
          )
          .future;
      final entryStreams = db.entryStreams;
      expect(entryStreams, 1);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.byIcon(Icons.menu));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final topicStreams = db.topicStreams;
      theme.notifyListeners();
      await tester.pump();
      expect(db.topicStreams, topicStreams);
      await tester.tap(find.text('Cài đặt').last);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final toggle = find.byKey(const Key('reduce_motion'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pump();
      expect(theme.reduceMotion, isTrue);
      await tester.tap(toggle);
      await tester.pump();
      expect(theme.reduceMotion, isFalse);
      await tester.tap(find.byIcon(Icons.arrow_back));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      expect(tester.state(find.byType(TopicDiaryScreen)), same(timeline));
      expect(db.entryStreams, entryStreams);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        tester
            .widget<FutureBuilder>(
              find
                  .descendant(
                    of: find.byType(AppearanceBackground),
                    matching: find.byWidgetPredicate(
                      (widget) => widget is FutureBuilder,
                    ),
                  )
                  .first,
            )
            .future,
        same(future),
      );
      for (var i = 0; i < 20 && tester.binding.hasScheduledFrame; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('My Diary title after OOBE', (tester) async {
    SharedPreferences.setMockInitialValues({'oobe_complete': true});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    await tester.pumpWidget(
      MyApp(db: db, theme: AppTheme(), oobeComplete: true),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('M Y  D I A R Y'), findsOneWidget);
    expect(find.text('My Diary'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('timeline has no tab bar and shows spaced brand title', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type == TopicType.diary);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('M Y  D I A R Y'), findsOneWidget);
    expect(find.text('Entries'), findsNothing);
    expect(find.text('Calendar'), findsNothing);
    expect(find.byTooltip('New diary'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('empty day filter keeps chip and escape actions', (tester) async {
    SharedPreferences.setMockInitialValues({});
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
          createdAt: DateTime(2026, 12, 11, 16, 21),
          updatedAt: DateTime(2026, 12, 11, 16, 21),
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
          locale: const Locale('en'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Marked'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CalendarTab), findsOneWidget);
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CalendarTab), findsNothing);
    expect(find.text('No diary on this day'), findsOneWidget);
    expect(find.byKey(const Key('day_filter_chip')), findsOneWidget);
    expect(find.text('M Y  D I A R Y'), findsOneWidget);
    expect(find.text('Pick another day'), findsOneWidget);
    expect(find.text('Show all entries'), findsOneWidget);
    await tester.tap(find.byKey(const Key('day_filter_chip')));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarTab), findsOneWidget);
    final selectedText = tester.widget<Text>(find.text('1'));
    final colors = Theme.of(tester.element(find.text('1'))).colorScheme;
    expect(selectedText.style!.color, colors.onPrimary);
    Navigator.of(tester.element(find.byType(CalendarTab))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('view_full_timeline')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No diary on this day'), findsNothing);
    expect(find.byKey(const Key('day_filter_chip')), findsNothing);
    expect(find.text('Marked'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('new diary body shows on timeline immediately after save', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    await tester.runAsync(db.init);
    final topic = (await tester.runAsync(db.getAllTopics))!.first;
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
          ChangeNotifierProvider<DatabaseService>.value(value: db),
          Provider<ContextService>.value(
            value: ContextService(positionProvider: () async => null),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: TopicDiaryScreen(topic: topic),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nhật ký mới'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Bài mới',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Hiện ngay',
    );
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byTooltip('Lưu').first);
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && !saved.isCompleted; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(saved.isCompleted, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Bài mới'), findsOneWidget);
    expect(find.text('Hiện ngay'), findsOneWidget);
    await tester.tap(find.text('Bài mới'));
    await tester.pumpAndSettle();
    expect(find.byType(DiaryViewerScreen), findsOneWidget);
    expect(find.text('Hiện ngay'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
