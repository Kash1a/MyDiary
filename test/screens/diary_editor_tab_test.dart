import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/models/topic.dart';
import 'package:my_diary/screens/diary_editor_tab.dart';
import 'package:my_diary/services/context_service.dart';
import 'package:my_diary/services/database.dart' show AppDatabase;
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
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

  testWidgets('composer chips are inset and date chevron sits with the time', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    final paper = find.byType(PaperEditorSurface);
    expect(find.widgetWithText(InputChip, 'Nắng / Quang đãng'), findsNothing);
    expect(find.widgetWithText(InputChip, 'Bình thường'), findsNothing);
    expect(find.byType(InputChip), findsNothing);
    expect(paper, findsOneWidget);
    final chevron = find.byIcon(Icons.keyboard_arrow_down);
    expect(chevron, findsOneWidget);
    final dateText = find.descendant(
      of: find.ancestor(of: chevron, matching: find.byType(InkWell)),
      matching: find.byType(Text),
    );
    expect(
      tester.getTopLeft(chevron).dx - tester.getTopRight(dateText).dx,
      lessThan(8),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  Future<void> openEditorOnRoute(
    WidgetTester tester, {
    DiaryEntry? entry,
  }) async {
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DiaryEditorTab(topic: topic, entry: entry),
                  ),
                );
              },
              child: const Text('open-editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-editor'));
    await tester.pumpAndSettle();
  }

  testWidgets('closing a blank new diary does not ask to discard', (
    tester,
  ) async {
    await openEditorOnRoute(tester);
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    expect(find.text('Hủy các thay đổi chưa lưu?'), findsNothing);
    expect(find.byType(DiaryEditorTab), findsNothing);
  });

  testWidgets('clearing typed content and toggles closes without discard', (
    tester,
  ) async {
    await openEditorOnRoute(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Nháp',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Nội dung',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      '',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Nội dung...'), '');
    await tester.tap(find.byTooltip('Tâm trạng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump();
    final bar = tester.widget<MoodWeatherBar>(find.byType(MoodWeatherBar));
    bar.onWeatherChanged(
      const Weather(
        condition: WeatherCondition.rainy,
        source: WeatherSource.manual,
      ),
    );
    await tester.pump();
    bar.onWeatherChanged(null);
    await tester.pump();
    Navigator.of(tester.element(find.byType(MoodWeatherBar))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    expect(find.text('Hủy các thay đổi chưa lưu?'), findsNothing);
    expect(find.byType(DiaryEditorTab), findsNothing);
  });

  testWidgets('closing an existing entry unchanged does not ask to discard', (
    tester,
  ) async {
    final now = DateTime(2026, 1, 2, 3, 4);
    final entry = DiaryEntry(
      id: 'edit-1',
      topicId: topic.id,
      createdAt: now,
      updatedAt: now,
      title: 'Cũ',
      location: const Location(name: ''),
      blocks: const [
        DiaryBlock(position: 0, type: BlockType.text, content: 'Nội dung'),
      ],
    );
    await openEditorOnRoute(tester, entry: entry);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Khác',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Cũ',
    );
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    expect(find.text('Hủy các thay đổi chưa lưu?'), findsNothing);
    expect(find.byType(DiaryEditorTab), findsNothing);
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
    expect(find.text('Lưu bản nháp?'), findsOneWidget);
    expect(find.text('Lưu bản nháp'), findsOneWidget);
    expect(find.text('Hủy thay đổi'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục viết'));
    await tester.pumpAndSettle();
    expect(find.text('Nháp'), findsOneWidget);
    expect(find.byType(DiaryEditorTab), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('saving a draft from the close dialog restores it later', (
    tester,
  ) async {
    await openEditorOnRoute(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Nháp giữ',
    );
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_draft_action')));
    await tester.pumpAndSettle();
    expect(find.byType(DiaryEditorTab), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), contains('Nháp giữ'));
    await openEditorOnRoute(tester);
    expect(find.text('Nháp giữ'), findsOneWidget);
  });

  testWidgets('discarding from the close dialog clears the draft', (
    tester,
  ) async {
    await openEditorOnRoute(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Nháp xóa',
    );
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('discard_changes_action')));
    await tester.pumpAndSettle();
    expect(find.byType(DiaryEditorTab), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
  });

  Future<void> openEditorSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  isScrollControlled: true,
                  enableDrag: false,
                  isDismissible: false,
                  builder: (_) => DiaryEditorTab(topic: topic),
                );
              },
              child: const Text('open-editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-editor'));
    await tester.pumpAndSettle();
  }

  double editorSheetDragDy(WidgetTester tester) {
    final transform = tester.widget<Transform>(
      find.byKey(const Key('editor_sheet_drag')),
    );
    return transform.transform.getTranslation().y;
  }

  testWidgets('light handle drag below threshold snaps the sheet back', (
    tester,
  ) async {
    await openEditorSheet(tester);
    final handle = tester.getCenter(find.byKey(const Key('sheet_drag_handle')));
    final gesture = await tester.startGesture(handle);
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(editorSheetDragDy(tester), closeTo(60, 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(editorSheetDragDy(tester), closeTo(0, 0.5));
    expect(find.byType(DiaryEditorTab), findsOneWidget);
    expect(find.text('Lưu bản nháp?'), findsNothing);
  });

  testWidgets('dragging an empty editor past threshold closes the sheet', (
    tester,
  ) async {
    await openEditorSheet(tester);
    await tester.fling(
      find.byKey(const Key('sheet_drag_handle')),
      const Offset(0, 400),
      800,
    );
    await tester.pumpAndSettle();
    expect(find.byType(DiaryEditorTab), findsNothing);
    expect(find.text('Lưu bản nháp?'), findsNothing);
  });

  testWidgets('dragging the editor handle then keep writing stays full-screen', (
    tester,
  ) async {
    await openEditorSheet(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Kéo xuống',
    );
    final handle = tester.getCenter(find.byKey(const Key('sheet_drag_handle')));
    final gesture = await tester.startGesture(handle);
    await gesture.moveBy(const Offset(0, 140));
    await tester.pump();
    expect(editorSheetDragDy(tester), greaterThan(100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Lưu bản nháp?'), findsOneWidget);
    expect(editorSheetDragDy(tester), closeTo(0, 0.5));
    await tester.tap(find.byKey(const Key('continue_writing_action')));
    await tester.pumpAndSettle();
    expect(find.byType(DiaryEditorTab), findsOneWidget);
    expect(find.text('Kéo xuống'), findsOneWidget);
    expect(find.text('Lưu bản nháp?'), findsNothing);
    final sheet = tester.getSize(find.byType(DiaryEditorTab));
    expect(sheet.height, greaterThan(tester.view.physicalSize.height / 4));
    final again = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('sheet_drag_handle'))),
    );
    await again.moveBy(const Offset(0, 50));
    await tester.pump();
    expect(editorSheetDragDy(tester), closeTo(50, 1));
    await again.up();
    await tester.pumpAndSettle();
    expect(editorSheetDragDy(tester), closeTo(0, 0.5));
    expect(find.byType(DiaryEditorTab), findsOneWidget);
  });

  testWidgets('editing an existing entry has no save-draft action', (
    tester,
  ) async {
    final now = DateTime(2026, 1, 2, 3, 4);
    final entry = DiaryEntry(
      id: 'edit-2',
      topicId: topic.id,
      createdAt: now,
      updatedAt: now,
      title: 'Cũ',
      location: const Location(name: ''),
      blocks: const [
        DiaryBlock(position: 0, type: BlockType.text, content: 'Nội dung'),
      ],
    );
    await openEditorOnRoute(tester, entry: entry);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Sửa',
    );
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    expect(find.text('Hủy các thay đổi chưa lưu?'), findsOneWidget);
    expect(find.byKey(const Key('save_draft_action')), findsNothing);
    await tester.tap(find.byKey(const Key('continue_writing_action')));
    await tester.pumpAndSettle();
    expect(find.text('Sửa'), findsOneWidget);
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

  testWidgets('save with title and body is readable immediately', (tester) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Kỷ niệm mới',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Nội dung tức thì',
    );
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byTooltip('Lưu').first);
    await waitForSave(tester, saved.future);
    final entries = await db.getAllDiaryEntries();
    expect(entries.single.title, 'Kỷ niệm mới');
    expect(entries.single.blocks.single.content, 'Nội dung tức thì');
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
    expect(find.widgetWithText(InputChip, 'Vui'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump();
    expect(find.widgetWithText(InputChip, 'Vui'), findsNothing);
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump();
    expect(find.widgetWithText(InputChip, 'Vui'), findsOneWidget);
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
    expect(find.widgetWithText(InputChip, 'Mưa'), findsWidgets);
    expect(find.text('Không chọn'), findsNothing);
    expect(find.byKey(const Key('weather_chip_none')), findsNothing);
    await tester.tap(find.byKey(const Key('weather_chip_rainy')));
    await tester.pump();
    expect(find.widgetWithText(InputChip, 'Mưa'), findsNothing);
    bar.onWeatherChanged(
      const Weather(
        condition: WeatherCondition.rainy,
        source: WeatherSource.manual,
      ),
    );
    await tester.pump();
    expect(find.widgetWithText(InputChip, 'Mưa'), findsWidgets);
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

  testWidgets('disposing the editor flushes a pending body draft', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Unsaved body',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), contains('Unsaved body'));
  });

  testWidgets('pausing the app flushes a pending metadata draft', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Body',
    );
    await tester.tap(find.byTooltip('Tâm trạng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mood_happy')));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), contains('"mood":"happy"'));
    await tester.pumpWidget(const SizedBox.shrink());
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
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Colors.transparent,
                elevation: 0,
                isScrollControlled: true,
                enableDrag: false,
                isDismissible: false,
                builder: (_) => DiaryEditorTab(topic: topic),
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

  testWidgets('custom mood empty OK does not select custom', (tester) async {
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
    await tester.tap(find.byKey(const Key('custom_mood_ok')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.widgetWithText(InputChip, 'Tùy chọn'), findsNothing);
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
    expect(entries.first.mood, isNull);
    expect(entries.first.customMoodLabel, '');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('editing existing entry does not leak into new-entry draft', (
    tester,
  ) async {
    final now = DateTime(2026, 3, 4);
    final entry = DiaryEntry(
      id: 'leak-1',
      topicId: topic.id,
      createdAt: now,
      updatedAt: now,
      title: 'Bài cũ',
      location: const Location(name: ''),
      blocks: const [
        DiaryBlock(position: 0, type: BlockType.text, content: 'Nội dung cũ'),
      ],
    );
    await openEditorOnRoute(tester, entry: entry);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Bài cũ sửa',
    );
    await tester.tap(find.byTooltip('Đóng').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('discard_changes_action')));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
    await openEditorOnRoute(tester);
    expect(find.text('Bài cũ'), findsNothing);
    expect(find.text('Bài cũ sửa'), findsNothing);
    expect(find.text('Nội dung cũ'), findsNothing);
  });

  testWidgets('saving a new entry leaves the next composer blank', (
    tester,
  ) async {
    await openEditorOnRoute(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Bài mới',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Nội dung mới',
    );
    final saved = Completer<void>();
    db.addListener(() {
      if (!saved.isCompleted) saved.complete();
    });
    await tester.tap(find.byTooltip('Lưu').first);
    await waitForSave(tester, saved.future);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_${topic.id}'), isNull);
    await openEditorOnRoute(tester);
    expect(find.text('Bài mới'), findsNothing);
    expect(find.text('Nội dung mới'), findsNothing);
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, 'Tiêu đề').first)
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('custom mood dialog confirms, dismisses, and clears', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tâm trạng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mood_custom')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('custom_mood_field')), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Tùy chọn'), findsNothing);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('custom_mood_field')), findsNothing);
    expect(find.widgetWithText(InputChip, 'Tùy chọn'), findsNothing);

    await tester.tap(find.byKey(const Key('mood_custom')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('custom_mood_field')),
      'Bình yên',
    );
    await tester.tap(find.byKey(const Key('custom_mood_ok')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Bình yên'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Tùy chọn'), findsNothing);

    await tester.tap(find.byKey(const Key('mood_custom')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('custom_mood_field')),
      'Đổi nhãn',
    );
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Bình yên'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Đổi nhãn'), findsNothing);

    await tester.tap(find.byKey(const Key('mood_custom')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('custom_mood_field')), '');
    await tester.tap(find.byKey(const Key('custom_mood_ok')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Bình yên'), findsNothing);
    expect(find.widgetWithText(InputChip, 'Tùy chọn'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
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
    expect(find.text('Không chọn'), findsNothing);
    expect(find.byKey(const Key('weather_chip_rainy')), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('weather_chip_rainy')))
          .color,
      isNotNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('weather refresh uses existing GPS and highlights weather', (
    tester,
  ) async {
    var requests = 0;
    final ctx = ContextService(
      positionProvider: () async => (lat: 37.35, lon: -121.95),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async =>
          (name: 'Santa Clara County', address: null),
      httpClient: MockClient((request) async {
        requests++;
        return http.Response(
          '{"current":{"weather_code":61,"temperature_2m":18}}',
          200,
        );
      }),
    );
    await ctx.init();
    await ctx.setWeatherAutoEnabled(true);
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic), ctx: ctx));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vị trí'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('location_toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Santa Clara County'), findsWidgets);
    await tester.tap(find.byTooltip('Thời tiết'));
    await tester.pumpAndSettle();
    expect(find.text('Không chọn'), findsNothing);
    expect(find.byKey(const Key('weather_chip_rainy')), findsOneWidget);
    await tester.tap(find.byKey(const Key('weather_refresh')));
    await tester.pumpAndSettle();
    expect(requests, greaterThanOrEqualTo(2));
    expect(find.byTooltip('Mưa'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('weather refresh shows SnackBar when Open-Meteo fails', (
    tester,
  ) async {
    final ctx = ContextService(
      positionProvider: () async => (lat: 21.0, lon: 105.0),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async =>
          (name: 'Hà Nội', address: null),
      httpClient: MockClient((request) async {
        return http.Response('error', 500);
      }),
    );
    await ctx.init();
    await ctx.setWeatherAutoEnabled(true);
    await tester.pumpWidget(wrap(DiaryEditorTab(topic: topic), ctx: ctx));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vị trí'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('location_toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thời tiết'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('weather_refresh')));
    await tester.pumpAndSettle();
    expect(find.text('Không lấy được thời tiết'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
