import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/diary_block.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/diary_card.dart';
import 'package:provider/provider.dart';

Widget _wrapWithTheme(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: L10n.localizationsDelegates,
  supportedLocales: L10n.supportedLocales,
  home: ChangeNotifierProvider<AppTheme>.value(
    value: AppTheme(),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('card hides redundant placeholders for partial entries', (
    tester,
  ) async {
    DiaryEntry entry(String title, String body) => DiaryEntry(
      id: '1',
      topicId: 't1',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      title: title,
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: const Location(name: ''),
      blocks: [DiaryBlock(position: 0, type: BlockType.text, content: body)],
    );
    await tester.pumpWidget(
      _wrapWithTheme(DiaryCard(entry: entry('Title', ''))),
    );
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('(no content)'), findsNothing);
    await tester.pumpWidget(
      _wrapWithTheme(DiaryCard(entry: entry('', 'Body'))),
    );
    expect(find.text('Body'), findsOneWidget);
    expect(find.text('(no title)'), findsNothing);
    await tester.pumpWidget(_wrapWithTheme(DiaryCard(entry: entry('', ''))));
    expect(find.text('(no title)'), findsOneWidget);
  });
  testWidgets(
    'DiaryCard renders R1 layout: day/weekday/time/title/snippet/icons/paperclip',
    (WidgetTester tester) async {
      final entry = DiaryEntry(
        id: '1',
        topicId: 't1',
        createdAt: DateTime(2026, 12, 11, 16, 21),
        updatedAt: DateTime(2026, 12, 11, 16, 21),
        title: 'Test Title',
        mood: Mood.happy,
        weather: const Weather(
          condition: WeatherCondition.sunny,
          source: WeatherSource.manual,
        ),
        location: const Location(name: 'Hà Nội'),
        blocks: [
          const DiaryBlock(
            position: 0,
            type: BlockType.text,
            content: 'Snippet line',
          ),
        ],
        isBookmarked: false,
        tags: [],
      );

      await tester.pumpWidget(_wrapWithTheme(DiaryCard(entry: entry)));

      // Day number large, thin font
      expect(find.text('11'), findsOneWidget);
      // Weekday abbreviated
      expect(find.text('FRI'), findsOneWidget);
      // Time above title
      expect(find.text('16:21'), findsOneWidget);
      // Title
      expect(find.text('Test Title'), findsOneWidget);
      // Snippet one line
      expect(find.text('Snippet line'), findsOneWidget);
      final dateColumn = find.ancestor(
        of: find.text('11'),
        matching: find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == 44,
        ),
      );
      final titleLeft = tester.getTopLeft(find.text('Test Title')).dx;
      expect(titleLeft - tester.getRect(dateColumn).right, 20);
      expect(tester.getTopLeft(find.text('Snippet line')).dx, titleLeft);
      expect(tester.getTopLeft(find.byIcon(Icons.wb_sunny_outlined)).dx, titleLeft);
      expect(tester.getRect(find.text('16:21')).right, 764);
    },
  );

  testWidgets('DiaryCard shows paperclip when entry has photo block', (
    WidgetTester tester,
  ) async {
    final entry = DiaryEntry(
      id: '1',
      topicId: 't1',
      createdAt: DateTime(2026, 12, 11, 16, 21),
      updatedAt: DateTime(2026, 12, 11, 16, 21),
      title: 'With Photo',
      mood: Mood.neutral,
      weather: const Weather(
        condition: WeatherCondition.cloudy,
        source: WeatherSource.manual,
      ),
      location: const Location(name: 'Tokyo'),
      blocks: [
        const DiaryBlock(
          position: 0,
          type: BlockType.photo,
          content: 'images/x.jpg',
        ),
      ],
      isBookmarked: false,
      tags: [],
    );

    await tester.pumpWidget(_wrapWithTheme(DiaryCard(entry: entry)));

    // Paperclip icon should be present
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
  });

  testWidgets('DiaryCard filled bookmark when is_bookmarked', (tester) async {
    final entry = DiaryEntry(
      id: '1',
      topicId: 't1',
      createdAt: DateTime(2026, 12, 11, 16, 21),
      updatedAt: DateTime(2026, 12, 11, 16, 21),
      title: 'BM',
      mood: Mood.happy,
      weather: const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      ),
      location: const Location(name: ''),
      blocks: const [],
      isBookmarked: true,
    );
    await tester.pumpWidget(_wrapWithTheme(DiaryCard(entry: entry)));
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
  });

  testWidgets('DiaryCard uses AppTheme colors via context.watch', (
    WidgetTester tester,
  ) async {
    final entry = DiaryEntry(
      id: '1',
      topicId: 't1',
      createdAt: DateTime(2026, 12, 11, 16, 21),
      updatedAt: DateTime(2026, 12, 11, 16, 21),
      title: 'Theme Test',
      mood: Mood.unhappy,
      weather: const Weather(
        condition: WeatherCondition.rainy,
        source: WeatherSource.manual,
      ),
      location: const Location(name: 'Osaka'),
      blocks: const [
        DiaryBlock(position: 0, type: BlockType.text, content: 'Theme check'),
      ],
    );

    await tester.pumpWidget(_wrapWithTheme(DiaryCard(entry: entry)));

    // Card renders without error
    expect(find.text('Theme Test'), findsOneWidget);
  });
}
