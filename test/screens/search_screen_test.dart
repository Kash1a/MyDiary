import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/screens/search_screen.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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

  testWidgets('tag filter chips AND hide unmatched diaries', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final topic = (await tester.runAsync(() => db.getAllTopics()))!.firstWhere(
      (t) => t.type.name == 'diary',
    );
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
    await tester.tap(find.byKey(const Key('tag_filter_a')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tag_filter_b')));
    await tester.pump();
    expect(find.text('Both'), findsOneWidget);
    expect(find.text('OnlyA'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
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
