import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/main.dart';
import 'package:my_diary/screens/lock_screen.dart';
import 'package:my_diary/services/app_lock_guard.dart';
import 'package:my_diary/services/auth_service.dart';
import 'package:my_diary/services/database.dart';
import 'package:my_diary/services/database_service.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DelayedAuth extends AuthService {
  DelayedAuth() : super(store: MemoryAuthStore());
  final result = Completer<bool>();
  bool pinSet = false;
  Completer<bool>? pending;
  @override
  Future<bool> isPinSet() =>
      pending?.future ??
      (result.isCompleted ? Future.value(pinSet) : result.future);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppLockGuard.resetForTest();
  });

  testWidgets('checking PIN hides app and lock covers pushed routes', (
    tester,
  ) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final auth = DelayedAuth();
    await tester.pumpWidget(
      MyApp(db: db, theme: AppTheme(), oobeComplete: false, auth: auth),
    );
    expect(find.byKey(const Key('lock_checking')), findsOneWidget);
    auth.result.complete(false);
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(
          body: Column(
            children: [
              Text('Private page'),
              TextField(key: Key('private_field')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Private page'), findsOneWidget);
    await tester.tap(find.byKey(const Key('private_field')));
    await tester.pump();
    expect(FocusManager.instance.primaryFocus?.context?.widget, isNotNull);
    auth.pinSet = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    await tester.pump();
    expect(find.byType(LockScreen), findsOneWidget);
    expect(
      tester
              .widget<TextField>(find.byKey(const Key('private_field')))
              .focusNode
              ?.hasFocus ??
          false,
      isFalse,
    );
    final lockState = tester.state(find.byType(LockScreen));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    auth.pending = Completer<bool>();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(tester.state(find.byType(LockScreen)), same(lockState));
    auth.pending!.complete(true);
    await tester.pump();
    final lockRect = tester.getRect(find.byType(LockScreen));
    expect(
      lockRect.contains(tester.getCenter(find.text('Private page'))),
      isTrue,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'valid cold-start bypass unlocks once, then normal startup locks',
    (tester) async {
      final db = DatabaseService(
        database: AppDatabase.withExecutor(NativeDatabase.memory()),
      );
      await tester.runAsync(() => db.init());
      addTearDown(db.dispose);

      final auth = DelayedAuth()..pinSet = true;
      auth.result.complete(true);
      expect(await AppLockGuard.consumeStartupBypassIfValid(), isFalse);
      await AppLockGuard.runSuppressed(() async {});
      final startupBypass = await AppLockGuard.consumeStartupBypassIfValid();
      await AppLockGuard.resetForTest();

      await tester.pumpWidget(
        MyApp(
          db: db,
          theme: AppTheme(),
          oobeComplete: false,
          auth: auth,
          startupBypass: startupBypass,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LockScreen), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MyApp(
          db: db,
          theme: AppTheme(),
          oobeComplete: false,
          auth: auth,
          startupBypass: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LockScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('slow resumed after picker grace does not show PIN', (
    tester,
  ) async {
    final db = DatabaseService(
      database: AppDatabase.withExecutor(NativeDatabase.memory()),
    );
    await tester.runAsync(() => db.init());
    addTearDown(db.dispose);
    final auth = DelayedAuth();
    auth.result.complete(false);
    await tester.pumpWidget(
      MyApp(db: db, theme: AppTheme(), oobeComplete: false, auth: auth),
    );
    await tester.pumpAndSettle();
    auth.pinSet = true;

    final pickerAction = AppLockGuard.runSuppressed(() async {});
    await pickerAction;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1500)),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.byType(LockScreen), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
