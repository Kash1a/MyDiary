import 'dart:io';

import 'package:drift/native.dart';
import 'package:my_diary/services/backup_service.dart';
import 'package:my_diary/services/storage_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_diary/main.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding saves profile and opens the diary topics', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await db.init();
    addTearDown(db.dispose);

    await tester.pumpWidget(
      MyApp(
        db: db,
        theme: AppTheme(),
        oobeComplete: false,
        auth: AuthService(store: MemoryAuthStore()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('oobe_name')), 'Test User');
    await tester.pump();
    await tester.tap(find.text('Hoàn tất'));
    await tester.pumpAndSettle();

    expect((await db.getProfile()).name, 'Test User');
    expect(find.text('Memo'), findsOneWidget);
    expect(find.text('Contacts'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getBool('oobe_complete'),
      isTrue,
    );
    await tester.tap(find.widgetWithText(ListTile, 'My Diary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diary').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Journey',
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'First body',
    );
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));
    final initial = (await db.getAllDiaryEntries()).single;

    // Reopen from the home screen after saving the editor.
    await tester.tap(find.widgetWithText(ListTile, 'My Diary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Journey'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sửa'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Tiêu đề').first,
      'Edited journey',
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nội dung...'),
      'Edited body',
    );
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đánh dấu'));
    await tester.pumpAndSettle();
    expect(find.text('Edited body'), findsOneWidget);
    expect((await db.getAllDiaryEntries()).single.id, initial.id);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_search')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('search_field')),
      'Edited journey',
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Edited journey'), findsOneWidget);

    final dir = await Directory.systemTemp.createTemp('diary_flow_');
    addTearDown(() => dir.delete(recursive: true));
    final backup = BackupService(
      db: db,
      storage: StorageService(documentsDir: dir),
    );
    final file = await backup.exportZip(outputDir: dir);
    await db.deleteDiaryEntry(initial.id);
    expect(await db.getAllDiaryEntries(), isEmpty);
    expect((await backup.importZip(file)).ok, isTrue);
    final restored = (await db.getAllDiaryEntries()).single;
    expect(restored.id, initial.id);
    expect(restored.title, 'Edited journey');
    expect(restored.blocks.single.content, 'Edited body');
    expect(restored.isBookmarked, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
