import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/screens/diary_viewer_screen.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _flushDb(WidgetTester tester) async {
  await tester.runAsync(() async {});
  await tester.pump();
}

class _TrackingDatabaseService extends DatabaseService {
  _TrackingDatabaseService({required super.database});

  late Completer<void> saved;

  @override
  Future<void> updateDiaryEntry(DiaryEntry entry) async {
    try {
      await super.updateDiaryEntry(entry);
      saved.complete();
    } catch (error, stackTrace) {
      saved.completeError(error, stackTrace);
      rethrow;
    }
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'dark reading sheet renders title and every text block in light colors',
    (tester) async {
      final db = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      addTearDown(db.dispose);
      late String id;
      await tester.runAsync(() async {
        await db.init();
        final topic = (await db.getAllTopics()).firstWhere(
          (t) => t.type == TopicType.diary,
        );
        id = await db.insertDiaryEntry(
          DiaryEntry(
            id: '',
            topicId: topic.id,
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 1),
            title: 'Readable title',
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
                content: 'First paragraph',
              ),
              DiaryBlock(
                position: 1,
                type: BlockType.text,
                content: 'Second paragraph',
              ),
            ],
          ),
        );
      });
      final appTheme = AppTheme();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppTheme>.value(value: appTheme),
            ChangeNotifierProvider<DatabaseService>.value(value: db),
          ],
          child: MaterialApp(
            theme: appTheme.darkTheme,
            locale: const Locale('en'),
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            home: DiaryViewerScreen(entryId: id),
          ),
        ),
      );
      await tester.pump();
      await _flushDb(tester);
      for (final text in [
        'Readable title',
        'First paragraph',
        'Second paragraph',
      ]) {
        expect(
          tester.widget<Text>(find.text(text)).style!.color!.computeLuminance(),
          greaterThan(0.5),
        );
      }
      final paragraph = tester.getRect(find.text('First paragraph'));
      expect(paragraph.left, 32);
      expect(
        tester.view.physicalSize.width / tester.view.devicePixelRatio -
            paragraph.right,
        32,
      );
      await tester.tap(find.byKey(const Key('entry_menu')));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      expect(find.byType(PopupMenuDivider), findsOneWidget);
      final deleteText = tester.widget<Text>(find.text('Delete'));
      expect(deleteText.style?.color, appTheme.darkTheme.colorScheme.error);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('editing updates the same entry and preserves its metadata', (
    tester,
  ) async {
    final db = _TrackingDatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    late final String id;
    await tester.runAsync(() async {
      await db.init();
      final topic = (await db.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      id = await db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          title: 'Original',
          mood: Mood.happy,
          weather: const Weather(
            condition: WeatherCondition.rainy,
            source: WeatherSource.manual,
          ),
          location: const Location(name: 'Tokyo'),
          isBookmarked: true,
          tags: const ['hello, world', 'travel'],
          blocks: const [
            DiaryBlock(
              position: 0,
              type: BlockType.text,
              content: 'Original body',
            ),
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
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: DiaryViewerScreen(entryId: id),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {});
    await tester.pump();
    await tester.tap(find.byTooltip('Sửa'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Edited',
    );
    await tester.pump();
    await tester.runAsync(() async {
      db.saved = Completer<void>();
      await tester.tap(find.byIcon(Icons.check));
      await db.saved.future;
    });
    await tester.pump();
    await tester.pump();
    final entries = await tester.runAsync(db.getAllDiaryEntries);
    expect(entries, hasLength(1));
    expect(entries!.single.id, id);
    expect(entries.single.title, 'Edited');
    expect(entries.single.isBookmarked, isTrue);
    expect(entries.single.tags, ['hello, world', 'travel']);
    expect(entries.single.location.name, 'Tokyo');
    expect(entries.single.blocks.single.content, 'Original body');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('viewer bookmark toggle updates icon', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    late final String id;
    await tester.runAsync(() async {
      await db.init();
      final topic = (await db.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      id = await db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 1, 10),
          updatedAt: DateTime(2026, 1, 1, 10),
          title: 'BM',
          mood: Mood.happy,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: 'Hà Nội'),
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'hi'),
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
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: DiaryViewerScreen(entryId: id),
        ),
      ),
    );
    await tester.pump();
    await _flushDb(tester);
    expect(find.byIcon(Icons.bookmark_outline), findsOneWidget);
    await tester.tap(find.byTooltip('Đánh dấu'));
    await tester.pump();
    await _flushDb(tester);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
    expect(find.text('Đã lưu kỷ niệm'), findsOneWidget);
    final stored = await tester.runAsync(() => db.getDiaryEntry(id));
    expect(stored!.isBookmarked, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('viewer shows custom mood label', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    late final String id;
    await tester.runAsync(() async {
      await db.init();
      final topic = (await db.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      id = await db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 1, 10),
          updatedAt: DateTime(2026, 1, 1, 10),
          title: 'Excited entry',
          mood: Mood.custom,
          customMoodLabel: 'Excited!',
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: ''),
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'hi'),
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
          locale: const Locale('vi'),
          localizationsDelegates: L10n.localizationsDelegates,
          supportedLocales: L10n.supportedLocales,
          home: DiaryViewerScreen(entryId: id),
        ),
      ),
    );
    await tester.pump();
    await _flushDb(tester);
    expect(find.text('Excited!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('viewer shows tags as chips below location', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    addTearDown(db.dispose);
    late final String id;
    await tester.runAsync(() async {
      await db.init();
      final topic = (await db.getAllTopics()).firstWhere(
        (t) => t.type == TopicType.diary,
      );
      id = await db.insertDiaryEntry(
        DiaryEntry(
          id: '',
          topicId: topic.id,
          createdAt: DateTime(2026, 1, 1, 10),
          updatedAt: DateTime(2026, 1, 1, 10),
          title: 'Tagged',
          mood: Mood.happy,
          weather: const Weather(
            condition: WeatherCondition.sunny,
            source: WeatherSource.manual,
          ),
          location: const Location(name: 'Hà Nội'),
          blocks: const [
            DiaryBlock(position: 0, type: BlockType.text, content: 'hi'),
          ],
          tags: const ['hello, world', 'travel'],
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
          home: DiaryViewerScreen(entryId: id),
        ),
      ),
    );
    await tester.pump();
    await _flushDb(tester);
    expect(find.text('#hello, world'), findsOneWidget);
    expect(find.text('#travel'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
