import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/widgets/app_motion.dart';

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
