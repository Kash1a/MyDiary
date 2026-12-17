import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/widgets/app_motion.dart';
import 'package:my_diary/widgets/liquid_glass.dart';

void main() {
  testWidgets('motion duration respects disabled animations', (tester) async {
    Duration? duration;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              duration = motionDuration(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    expect(duration, Duration.zero);
  });

  testWidgets('sheet opens with easing and disables blur during drag', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) =>
                    const Scaffold(body: LiquidGlassPill(child: Text('Glass'))),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getTopLeft(find.byType(Scaffold).last).dy, lessThan(150));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
      isTrue,
    );
    final gesture = await tester.startGesture(const Offset(400, 65));
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(
      tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
      isFalse,
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(
      tester.widget<BackdropFilter>(find.byType(BackdropFilter)).enabled,
      isTrue,
    );
  });

  testWidgets('dragging the sheet header closes the route', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                AppSheetRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Sheet')),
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
    await tester.dragFrom(const Offset(400, 65), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Sheet'), findsNothing);
  });

  testWidgets('dragging down a list at the top closes the sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                AppSheetRoute<void>(
                  builder: (_) => Scaffold(
                    body: ListView(
                      children: List.generate(
                        30,
                        (index) => ListTile(title: Text('Item $index')),
                      ),
                    ),
                  ),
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
    await tester.drag(find.text('Item 2'), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Item 2'), findsNothing);
  });

  testWidgets('bouncing list drag moves the sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) => Scaffold(
                  body: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: List.generate(
                      30,
                      (index) => ListTile(title: Text('Item $index')),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.byType(Scaffold).last).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Item 2')),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();
    final dragged = tester.getTopLeft(find.byType(Scaffold).last).dy;
    expect(dragged - before, greaterThan(50));
    await gesture.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byType(Scaffold).last).dy,
      lessThan(dragged - 20),
    );
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('body drag follows pointer and a short drag returns', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) =>
                    const Scaffold(body: Center(child: Text('Sheet body'))),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('Sheet body'));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Sheet body')),
    );
    await gesture.moveBy(const Offset(0, 80));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('Sheet body')).dy - before.dy,
      greaterThan(50),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Sheet body'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Sheet body')).dy,
      closeTo(before.dy, 1),
    );
  });

  testWidgets('long body drag dismisses from the dragged position', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) =>
                    const Scaffold(body: Center(child: Text('Sheet body'))),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Sheet body')),
    );
    await gesture.moveBy(const Offset(0, 220));
    await tester.pump();
    final beforeRelease = tester.getTopLeft(find.text('Sheet body')).dy;
    await gesture.up();
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('Sheet body')).dy,
      closeTo(beforeRelease, 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sheet body'), findsNothing);
  });

  testWidgets('fast short fling on a list dismisses the sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) => Scaffold(
                  body: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: List.generate(
                      30,
                      (index) => ListTile(title: Text('List item $index')),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.fling(find.text('List item 2'), const Offset(0, 100), 1200);
    await tester.pumpAndSettle();
    expect(find.text('List item 2'), findsNothing);
  });

  testWidgets('fast short body fling dismisses the sheet', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) =>
                    const Scaffold(body: Center(child: Text('Fling sheet'))),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.fling(find.text('Fling sheet'), const Offset(0, 80), 1200);
    await tester.pumpAndSettle();
    expect(find.text('Fling sheet'), findsNothing);
  });

  testWidgets('blocked sheet pop restores the sheet', (tester) async {
    var popAttempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              AppSheetRoute<void>(
                builder: (_) => PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) {
                    if (!didPop) popAttempts++;
                  },
                  child: const Scaffold(
                    body: Center(child: Text('Guarded sheet')),
                  ),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final start = tester.getTopLeft(find.text('Guarded sheet')).dy;
    await tester.drag(find.text('Guarded sheet'), const Offset(0, 220));
    await tester.pumpAndSettle();
    expect(popAttempts, 1);
    expect(find.text('Guarded sheet'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Guarded sheet')).dy, closeTo(start, 1));
  });

  testWidgets('cancelled deep drag restores the open sheet', (tester) async {
    late AppSheetRoute<void> route;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                route = AppSheetRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Sheet')),
                );
                Navigator.of(context).push(route);
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(const Offset(400, 65));
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump();
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(route.isCurrent, isTrue);
    expect(route.animation!.value, closeTo(1, 0.001));
  });

  testWidgets('deep drag back up leaves barrier dismissible', (tester) async {
    late AppSheetRoute<void> route;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                route = AppSheetRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Sheet')),
                );
                Navigator.of(context).push(route);
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(const Offset(400, 65));
    await gesture.moveBy(const Offset(0, 470));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -470));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(route.isCurrent, isTrue);
    await tester.tapAt(const Offset(400, 15));
    await tester.pumpAndSettle();
    expect(route.isActive, isFalse);
    expect(find.text('Sheet'), findsNothing);
  });

  testWidgets('drag dismissal removes route from navigator', (tester) async {
    late AppSheetRoute<void> route;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                route = AppSheetRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Sheet')),
                );
                Navigator.of(context).push(route);
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(400, 65), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(route.isActive, isFalse);
    expect(find.text('Sheet'), findsNothing);
  });

  testWidgets('switcher uses fade without slide', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: motionSwitcherTransition(
          const SizedBox(key: Key('switched')),
          const AlwaysStoppedAnimation<double>(1),
        ),
      ),
    );
    expect(find.byType(FadeTransition), findsOneWidget);
    expect(find.byType(SlideTransition), findsNothing);
  });
}
