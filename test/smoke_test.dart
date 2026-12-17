import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/main.dart';
import 'package:my_diary/screens/topic_diary_screen.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('OOBE renders on first launch', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    await tester.pumpWidget(
      MyApp(db: db, theme: AppTheme(), oobeComplete: false),
    );
    await tester.pump();
    expect(find.text('Tiếp tục'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Timeline opens with the default diary after OOBE', (
    tester,
  ) async {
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
    expect(find.byType(TopicDiaryScreen), findsOneWidget);
    final screen = tester.widget<TopicDiaryScreen>(
      find.byType(TopicDiaryScreen),
    );
    final topics = await tester.runAsync(db.getAllTopics);
    expect(screen.topic.id, topics!.first.id);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
