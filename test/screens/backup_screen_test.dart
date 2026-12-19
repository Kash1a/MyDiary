import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/app_localizations.dart';
import 'package:my_diary/screens/backup_screen.dart';
import 'package:my_diary/services/app_lock_guard.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SavePicker extends FilePickerPlatform {
  Uri? result;
  Uint8List? bytes;
  String? fileName;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.fileName = fileName;
    this.bytes = bytes;
    return result;
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppLockGuard.resetForTest();
  });

  tearDown(() async {
    await AppLockGuard.resetForTest();
  });

  testWidgets('import warns before choosing a backup', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<DatabaseService>.value(
        value: db,
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BackupScreen(),
        ),
      ),
    );
    await tester.tap(find.text('Nhập'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ghi đè dữ liệu trùng ID'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final saved in [true, false]) {
      testWidgets(
        '$platform export ${saved ? 'saves' : 'cancels'} through picker',
        (tester) async {
          debugDefaultTargetPlatformOverride = platform;
          final previous = FilePickerPlatform.instance;
          final picker = _SavePicker()
            ..result = saved ? Uri.file('/backup.zip') : null;
          FilePickerPlatform.instance = picker;
          addTearDown(() {
            FilePickerPlatform.instance = previous;
            debugDefaultTargetPlatformOverride = null;
          });
          final db = DatabaseService(
            database: AppDatabase.withExecutor(NativeDatabase.memory()),
          );
          await tester.runAsync(() => db.init());
          addTearDown(db.dispose);
          await tester.pumpWidget(
            ChangeNotifierProvider<DatabaseService>.value(
              value: db,
              child: const MaterialApp(
                locale: Locale('vi'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: BackupScreen(),
              ),
            ),
          );
          await tester.tap(find.text('Xuất'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Tiếp tục'));
          await tester.pumpAndSettle();
          await tester.pump(const Duration(milliseconds: 700));
          expect(picker.fileName, endsWith('.zip'));
          expect(
            ZipDecoder().decodeBytes(picker.bytes!).files.map((f) => f.name),
            contains('backup.json'),
          );
          expect(find.text('Đã xuất'), saved ? findsOneWidget : findsNothing);
          await AppLockGuard.resetForTest();
        },
      );
    }
  }
  for (final locale in ['en', 'ja']) {
    testWidgets('unencrypted warning is localized in $locale', (tester) async {
      final db = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      await tester.runAsync(() => db.init());
      addTearDown(db.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<DatabaseService>.value(
          value: db,
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const BackupScreen(),
          ),
        ),
      );
      await tester.tap(find.text(locale == 'en' ? 'Export' : '書き出し'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(locale == 'en' ? 'not encrypted' : '暗号化されていません'),
        findsOneWidget,
      );
    });
  }

  testWidgets('unencrypted export warns even without location', (tester) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<DatabaseService>.value(
        value: db,
        child: const MaterialApp(
          locale: Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BackupScreen(),
        ),
      ),
    );
    await tester.tap(find.text('Xuất'));
    await tester.pumpAndSettle();
    expect(find.textContaining('không được mã hóa'), findsOneWidget);
    expect(find.text('Hủy'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
  });
}
