import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/screens/diary_editor_tab.dart';
import 'package:my_diary/services/context_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/liquid_glass.dart';
import 'package:my_diary/widgets/mood_weather_bar.dart';
import 'package:my_diary/widgets/paper_editor_surface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseService db;
  late Topic topic;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    topic = (await db.getAllTopics()).firstWhere(
      (t) => t.type == TopicType.diary,
    );
  });

  tearDown(() async {
    await db.db.close();
    db.dispose();
  });

  Future<void> waitForSave(WidgetTester tester, Future<void> saved) async {
    var completed = false;
    saved.then((_) => completed = true);
    await tester.runAsync(() async {
      for (var i = 0; i < 100 && !completed; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(completed, isTrue, reason: 'Diary save did not finish');
  }

  Widget wrap(Widget child, {ContextService? ctx}) => MultiProvider(
    providers: [
      ChangeNotifierProvider<AppTheme>.value(value: AppTheme()),
      ChangeNotifierProvider<DatabaseService>.value(value: db),
      Provider<ContextService>.value(
        value: ctx ?? ContextService(positionProvider: () async => null),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('vi'),
      localizationsDelegates: L10n.localizationsDelegates,
      supportedLocales: L10n.supportedLocales,
      home: child,
    ),
  );

  testWidgets('editor paper is dark in dark mode', (tester) async {
    await tester.pumpWidget(
      wrap(
        Theme(
          data: AppTheme().darkTheme,
          child: DiaryEditorTab(topic: topic),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final paper = find.byType(PaperEditorSurface);
    final material = tester.widget<Material>(
      find.descendant(of: paper, matching: find.byType(Material)).first,
    );
    expect(
      ThemeData.estimateBrightnessForColor(material.color!),
      Brightness.dark,
    );
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(material.color, scaffold.backgroundColor);
    for (final hint in ['Tiêu đề', 'Nội dung...', 'Thẻ']) {
      final field = find.widgetWithText(TextField, hint);
      expect(
        tester.getTopLeft(field).dx - tester.getTopLeft(paper).dx,
        greaterThanOrEqualTo(32),
      );
    }
    for (final tooltip in [
      'Tâm trạng',
      'Vị trí',
      'Thời tiết',
      'Đánh dấu',
      'Thư viện',
      'Thẻ',
    ]) {
      final button = find.byTooltip(tooltip);
      expect(button, findsOneWidget);
      final iconButton = tester.widget<IconButton>(
        find.ancestor(of: button, matching: find.byType(IconButton)).first,
      );
      final color =
          iconButton.color ??
          Theme.of(tester.element(button)).colorScheme.onSurface;
      expect(ThemeData.estimateBrightnessForColor(color), Brightness.light);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('closing an edited diary asks before discarding', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Nháp',
    );
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    expect(find.text('Hủy các thay đổi chưa lưu?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục viết'));
    await tester.pumpAndSettle();
    expect(find.text('Nháp'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('long location is ellipsized within the editor', (tester) async {
    final now = DateTime(2026);
    final entry = DiaryEntry(
      id: 'long-location',
      topicId: topic.id,
      createdAt: now,
      updatedAt: now,
      title: '',
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: Location(name: 'Long location ' * 30),
      blocks: const [],
    );
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic, entry: entry)));
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(find.text('Long location ' * 30));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('tapping blank editor space focuses the body', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    final area = find.byKey(const Key('body_focus_area'));
    expect(tester.getSize(area).height, greaterThan(100));
    await tester.tap(area);
    await tester.pump();
    final field = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Nội dung...'),
    );
    expect(field.focusNode!.hasFocus, isTrue);
    tester.testTextInput.enterText('Văn bản');
    await tester.pump();
    expect(find.text('Văn bản'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('title-only save creates an entry', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Pending',
    );
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byTooltip('Lưu').first);
    await waitForSave(tester, saved.future);
    final entries = await db.getAllDiaryEntries();
    expect(entries.single.title, 'Pending');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('blank title and body do not create entry or draft', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Tiêu đề'), '   ');
    await tester.enterText(find.widgetWithText(TextField, 'Nội dung...'), '  ');
    await tester.tap(find.byTooltip('Lưu'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(await db.getAllDiaryEntries(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('body changes save a draft without editing the title', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body draft',
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), contains('Body draft'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('changing mood after saving updates the draft after debounce', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body',
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.tap(find.byTooltip('Tâm trạng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), contains('"mood":"happy"'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('weather and GPS changes update an existing draft', (
    tester,
  ) async {
    final ctx = ContextService(
      positionProvider: () async => (lat: 21.0, lon: 105.0),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async =>
          (name: 'Hà Nội', address: null),
    );
    await ctx.init();
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic), ctx: ctx));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body',
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.tap(find.byTooltip('Thời tiết'));
    await tester.pumpAndSettle();
    final bar = tester.widget<MoodWeatherBar>(find.byType(MoodWeatherBar));
    bar.onWeatherChanged(
      const Weather(
        condition: WeatherCondition.rainy,
        source: WeatherSource.manual,
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('draft_${topic.id}'),
      contains('"condition":"rainy"'),
    );
    await tester.tap(find.byKey(const Key('location_toggle')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(prefs.getString('draft_${topic.id}'), contains('Hà Nội'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('existing entry metadata changes do not save a draft', (
    tester,
  ) async {
    final now = DateTime(2026);
    final entry = DiaryEntry(
      id: 'existing',
      topicId: topic.id,
      createdAt: now,
      updatedAt: now,
      title: 'Existing',
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: const Location(name: ''),
      blocks: const [],
    );
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic, entry: entry)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tâm trạng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump(const Duration(seconds: 3));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disposing the editor cancels a pending body draft', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Unsaved body',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
  });

  testWidgets('clearing the body clears a previously saved draft', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    final body = find.widgetWithText(TextField, 'Nội dung...');
    await tester.enterText(body, 'Old body');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.enterText(body, '');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('editor text aligns 32 pixels inside the sheet in both themes', (
    tester,
  ) async {
    for (final theme in [AppTheme().lightTheme, AppTheme().darkTheme]) {
      await tester.pumpWidget(
        wrap(
          Theme(
            data: theme,
            child: DiaryEditorTab(topic: topic),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final paper = tester.getRect(find.byType(PaperEditorSurface));
      final close = tester.getRect(find.byTooltip('Đóng').first);
      final save = tester.getRect(find.byTooltip('Lưu').first);
      expect(close.left, greaterThanOrEqualTo(16));
      expect(
        tester.view.physicalSize.width / tester.view.devicePixelRatio -
            save.right,
        greaterThanOrEqualTo(16),
      );
      for (final hint in ['Tiêu đề', 'Nội dung...', 'Thẻ']) {
        final field = find.widgetWithText(TextField, hint);
        final editable = find.descendant(
          of: field,
          matching: find.byType(EditableText),
        );
        final rect = tester.getRect(editable);
        expect(rect.left - paper.left, 32, reason: hint);
        expect(paper.right - rect.right, 32, reason: hint);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('sheet toolbar tracks keyboard and body receives focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                LiquidGlassSheetRoute<void>(
                  builder: (_) => DiaryEditorTab(topic: topic),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextField, 'Nội dung...'));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final screenHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final keyboardTop = screenHeight - 300 / tester.view.devicePixelRatio;
    final toolbarBottom = tester
        .getBottomLeft(find.byKey(const Key('add_photo_block')))
        .dy;
    expect(keyboardTop - toolbarBottom, inInclusiveRange(0, 40));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('toolbar stays directly above keyboard', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    final icon = find.byKey(const Key('add_photo_block'));
    final before = tester.getBottomLeft(icon).dy;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final after = tester.getBottomLeft(icon).dy;
    expect(before - after, closeTo(300 / tester.view.devicePixelRatio, 1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('editor shows mood, weather, location, add block buttons', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byTooltip('Tâm trạng'), findsWidgets);
    expect(find.byTooltip('Vị trí'), findsWidgets);
    expect(find.byTooltip('Thời tiết'), findsWidgets);
    expect(find.byTooltip('Đánh dấu'), findsWidgets);
    expect(find.byKey(const Key('add_photo_block')), findsOneWidget);
    expect(find.byTooltip('Thẻ'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('save persists mood weather location and text block', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Hello',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body',
    );
    await tester.ensureVisible(find.byIcon(Icons.check));
    await tester.pump();
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byIcon(Icons.check));
    await waitForSave(tester, saved.future);

    final entries = await db.watchDiaryEntries(topic.id).first;
    expect(entries, isNotEmpty);
    expect(entries.first.title, 'Hello');
    expect(entries.first.blocks.first.content, 'Body');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('custom mood with empty label saves as custom', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Mooded',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body',
    );
    await tester.tap(find.byTooltip('Tâm trạng'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('mood_custom')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mood_custom')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('custom_mood_field')), '');
    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(const Offset(20, 20));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byIcon(Icons.check));
    await tester.pump();
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byIcon(Icons.check));
    await waitForSave(tester, saved.future);

    final entries = await db.watchDiaryEntries(topic.id).first;
    expect(entries.first.mood, Mood.custom);
    expect(entries.first.customMoodLabel, '');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('save persists quoted tag with comma as one tag', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Tagged',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body',
    );
    await tester.enterText(
      find.byKey(const Key('tags_input')),
      '"hello, world", travel',
    );
    await tester.ensureVisible(find.byIcon(Icons.check));
    await tester.pump();
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byIcon(Icons.check));
    await waitForSave(tester, saved.future);

    final entries = await db.watchDiaryEntries(topic.id).first;
    expect(entries.first.tags, ['hello, world', 'travel']);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('photo-only entry can be saved', (tester) async {
    await tester.pumpWidget(
      wrap(
        DiaryEditorTab(topic: topic, pickPhoto: () async => 'images/test.jpg'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_photo_block')));
    await tester.pump();
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byTooltip('Lưu'));
    await waitForSave(tester, saved.future);
    final entries = await db.getAllDiaryEntries();
    expect(entries.single.hasPhoto, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Photo button adds a photo block without locking UI', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        DiaryEditorTab(topic: topic, pickPhoto: () async => 'images/test.jpg'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.ensureVisible(find.byKey(const Key('add_photo_block')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('add_photo_block')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('images/test.jpg'), findsOneWidget);
    expect(find.byKey(const Key('add_photo_block')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('GPS does not fetch weather when auto weather is disabled', (
    tester,
  ) async {
    var requests = 0;
    final ctx = ContextService(
      positionProvider: () async => (lat: 21.0, lon: 105.0),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async =>
          (name: 'Hà Nội', address: null),
      httpClient: MockClient((request) async {
        requests++;
        return http.Response(
          '{"current":{"weather_code":61,"temperature_2m":24}}',
          200,
        );
      }),
    );
    await ctx.init();
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic), ctx: ctx));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vị trí'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('location_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Hà Nội'), findsWidgets);
    expect(requests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('location toggle fetches GPS and Open-Meteo weather', (
    tester,
  ) async {
    final ctx = ContextService(
      positionProvider: () async => (lat: 21.0278, lon: 105.8342),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async =>
          (name: 'Hà Nội', address: null),
      httpClient: MockClient((request) async {
        return http.Response(
          '{"current":{"weather_code":61,"temperature_2m":24.2}}',
          200,
        );
      }),
    );
    await ctx.init();
    await ctx.setWeatherAutoEnabled(true);

    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic), ctx: ctx));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tap(find.byTooltip('Vị trí'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.byKey(const Key('location_toggle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('location_toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('Hà Nội'), findsWidgets);
    expect(find.textContaining('Mưa'), findsWidgets);
    expect(find.textContaining('Theo vị trí GPS'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
