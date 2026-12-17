import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/screens/search_screen.dart';
import 'package:my_diary/services/database.dart'
    show AppDatabase, ContactsCompanion;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('active search refreshes when matching entries are added', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type.name == 'diary');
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
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.enterText(find.byKey(const Key('search_field')), 'Needle');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () async =>
          db.insertDiaryEntry(await _sample(topic.id, 'Needle entry', ['tag'])),
    );
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Needle entry'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('long press manages tags and recent history', (tester) async {
    SharedPreferences.setMockInitialValues({
      'search_recent_queries': '["first","second"]',
    });
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type.name == 'diary');
    await tester.runAsync(
      () async =>
          db.insertDiaryEntry(await _sample(topic.id, 'Entry', ['old'])),
    );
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
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('tag_filter_old')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi tên'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'new');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tag_filter_new')), findsOneWidget);
    await tester.longPress(find.byKey(const Key('tag_filter_new')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tag_filter_new')), findsNothing);
    await tester.longPress(find.text('first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa'));
    await tester.pumpAndSettle();
    expect(find.text('first'), findsNothing);
    await tester.tap(find.text('Xóa tất cả'));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('empty search shows empty/recent state', (tester) async {
    SharedPreferences.setMockInitialValues({});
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
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('search_field')), findsOneWidget);
    expect(find.text('Nhập từ khóa để tìm'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('contact-only match shows no diary results', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    await tester.runAsync(
      () => db.db
          .into(db.db.contacts)
          .insert(
            ContactsCompanion.insert(
              id: 'c',
              topicId: 'old-topic',
              name: 'UniqueContact',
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
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: SearchScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('search_field')),
      'UniqueContact',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(find.text('Không có kết quả'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('single tag hides match mode and uses color scheme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type.name == 'diary');
    await tester.runAsync(
      () async => db.insertDiaryEntry(await _sample(topic.id, 'Only', ['one'])),
    );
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
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('tag_match_mode')), findsNothing);
    expect(tester.getTopLeft(find.byKey(const Key('search_field'))).dx, 20);
    expect(tester.getTopLeft(find.text('Thẻ')).dx, 20);
    expect(tester.getTopLeft(find.byKey(const Key('tag_filter_one'))).dx, 20);
    expect(
      tester.getTopLeft(find.byTooltip('Đóng')).dx,
      greaterThanOrEqualTo(16),
    );
    final chipFinder = find.descendant(
      of: find.byKey(const Key('tag_filter_one')),
      matching: find.byType(FilterChip),
    );
    final chip = tester.widget<FilterChip>(chipFinder);
    final scheme = Theme.of(tester.element(chipFinder)).colorScheme;
    expect(chip.backgroundColor, scheme.surfaceContainerHigh);
    expect(chip.selectedColor, scheme.primaryContainer);
    expect(chip.labelStyle?.color, scheme.onSurface);
    expect(chip.side?.color, scheme.outlineVariant);
    await tester.tap(chipFinder);
    await tester.pump();
    final selected = tester.widget<FilterChip>(chipFinder);
    expect(selected.labelStyle?.color, scheme.onPrimaryContainer);
    expect(selected.side?.color, scheme.primary);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('tag filter chips AND hide unmatched diaries', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type.name == 'diary');
    final both = await _sample(topic.id, 'Both', const ['a', 'b']);
    final onlyA = await _sample(topic.id, 'OnlyA', const ['a']);
    await tester.runAsync(() => db.insertDiaryEntry(both));
    await tester.runAsync(() => db.insertDiaryEntry(onlyA));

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
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('tag_filter_a')), findsOneWidget);
    expect(find.byKey(const Key('tag_match_mode')), findsNothing);
    await tester.tap(find.byKey(const Key('tag_filter_a')));
    await tester.pump();
    expect(find.byKey(const Key('tag_match_mode')), findsNothing);
    await tester.tap(find.byKey(const Key('tag_filter_b')));
    await tester.pump();
    expect(find.text('Khớp tất cả'), findsOneWidget);
    expect(find.text('Both'), findsOneWidget);
    expect(find.text('OnlyA'), findsNothing);
    await tester.tap(find.byKey(const Key('tag_match_mode')));
    await tester.pumpAndSettle();
    expect(find.text('Khớp bất kỳ'), findsOneWidget);
    expect(find.text('OnlyA'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tag_filter_b')));
    await tester.pump();
    expect(find.byKey(const Key('tag_match_mode')), findsNothing);
    final entries = (await tester.runAsync(() => db.getAllDiaryEntries()))!;
    final deleted = entries.firstWhere((e) => e.title == 'Both');
    await tester.runAsync(() => db.deleteDiaryEntry(deleted.id));
    await tester.pump();
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tag_filter_b')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('saved chip filters bookmarked diaries', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!
        .firstWhere((t) => t.type.name == 'diary');
    await tester.runAsync(() async {
      await db.insertDiaryEntry(await _sample(topic.id, 'Keep me', const []));
      await db.insertDiaryEntry(
        (await _sample(topic.id, 'Skip me', const [])).copyWith(
          id: 'skip',
        ),
      );
      final keep = (await db.getAllDiaryEntries()).firstWhere(
        (e) => e.title == 'Keep me',
      );
      await db.setBookmarked(keep.id, true);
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
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('bookmark_filter_chip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('bookmark_filter_chip')));
    await tester.pump();
    expect(find.text('Keep me'), findsOneWidget);
    expect(find.text('Skip me'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<DiaryEntry> _sample(
  String topicId,
  String title,
  List<String> tags,
) async {
  return DiaryEntry(
    id: '',
    topicId: topicId,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    title: title,
    mood: Mood.happy,
    weather: const Weather(
      condition: WeatherCondition.sunny,
      source: WeatherSource.manual,
    ),
    location: const Location(name: ''),
    blocks: const [DiaryBlock(position: 0, type: BlockType.text, content: 'x')],
    tags: tags,
  );
}
