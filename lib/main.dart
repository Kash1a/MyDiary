import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';
import 'screens/lock_screen.dart';
import 'screens/oobe_screen.dart';
import 'screens/topic_diary_screen.dart';
import 'services/auth_service.dart';
import 'services/app_lock_guard.dart';
import 'services/diary_widget_service.dart';
import 'services/pwa_shortcut.dart';
import 'services/context_service.dart';
import 'services/database_service.dart';
import 'services/web_storage_service.dart';
import 'theme/app_theme.dart';
import 'platform/browser_chrome.dart';
import 'platform/browser_lifecycle.dart';
import 'widgets/ios_home_banner.dart';
import 'widgets/offline_indicator.dart';
import 'widgets/pwa_install_banner.dart';
import 'widgets/web_app_frame.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final startupBypass = await AppLockGuard.consumeStartupBypassIfValid();
  await initializeDateFormatting('vi');
  await initializeDateFormatting('en');
  await initializeDateFormatting('ja');
  final webStorage = WebStorageService();
  await webStorage.requestPersistence();
  await webStorage.estimateQuota();
  final db = DatabaseService();
  await db.init();
  final sp = await SharedPreferences.getInstance();
  final oobeDone = sp.getBool('oobe_complete') ?? false;
  final theme = AppTheme();
  await theme.loadFromPrefs();
  final auth = AuthService();
  await auth.init();
  final ctx = ContextService(auth: auth);
  await ctx.init();
  runApp(
    MyApp(
      db: db,
      theme: theme,
      oobeComplete: oobeDone,
      contextService: ctx,
      auth: auth,
      startupBypass: startupBypass,
      launchUri: kIsWeb
          ? Uri.base.toString()
          : WidgetsBinding.instance.platformDispatcher.defaultRouteName,
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    required this.db,
    required this.theme,
    required this.oobeComplete,
    this.contextService,
    this.auth,
    this.startupBypass = false,
    this.pwaUx,
    this.launchUri,
  });

  final DatabaseService db;
  final AppTheme theme;
  final bool oobeComplete;
  final ContextService? contextService;
  final AuthService? auth;
  final bool startupBypass;
  final PwaUxState? pwaUx;
  final String? launchUri;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late final AuthService _auth;
  late final PwaUxState _pwaUx;
  bool _locked = false;
  bool _checkingLock = true;
  int _lockCheckGeneration = 0;

  @override
  void initState() {
    super.initState();
    _auth = widget.auth ?? AuthService();
    _pwaUx = widget.pwaUx ?? PwaUxState(attachBrowser: true);
    WidgetsBinding.instance.addObserver(this);
    attachBrowserLifecycle(
      onHidden: () => _handleLifecycleBackground(),
      onVisible: () => _handleLifecycleResumed(),
    );
    _checkLock();
  }

  Future<void> _checkLock() async {
    final generation = ++_lockCheckGeneration;
    if (widget.startupBypass) {
      if (!mounted || generation != _lockCheckGeneration) return;
      setState(() {
        _locked = false;
        _checkingLock = false;
      });
      return;
    }
    final pinSet = await _auth.isPinSet();
    if (!mounted || generation != _lockCheckGeneration) return;
    if (AppLockGuard.isSuppressed) {
      setState(() => _checkingLock = false);
      return;
    }
    setState(() {
      _locked = pinSet;
      _checkingLock = false;
    });
  }

  void _handleLifecycleResumed() {
    AppLockGuard.onResumed();
  }

  void _handleLifecycleBackground() {
    if (AppLockGuard.isSuppressed) {
      AppLockGuard.markBackgroundWhileSuppressed();
      return;
    }
    if (_locked) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (mounted) setState(() => _checkingLock = true);
    unawaited(_checkLock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) return;
    if (state == AppLifecycleState.resumed) {
      _handleLifecycleResumed();
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _handleLifecycleBackground();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppTheme>.value(value: widget.theme),
        ChangeNotifierProvider<DatabaseService>.value(value: widget.db),
        Provider<ContextService>.value(
          value: widget.contextService ?? ContextService(),
        ),
        Provider<AuthService>.value(value: _auth),
        ChangeNotifierProvider<PwaUxState>.value(value: _pwaUx),
      ],
      child: Consumer<AppTheme>(
        builder: (context, appTheme, _) {
          final isDark = appTheme.mode == ThemeMode.dark;
          final themeColor = isDark
              ? appTheme.darkTheme.colorScheme.surface
              : appTheme.accent;
          setBrowserThemeColor(
            '#${(themeColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
          );
          return MaterialApp(
            title: 'My Diary',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const AppScrollBehavior(),
            themeAnimationDuration:
                (appTheme.reduceMotion ||
                    (MediaQuery.maybeOf(context)?.disableAnimations ??
                        WidgetsBinding
                            .instance
                            .platformDispatcher
                            .accessibilityFeatures
                            .disableAnimations))
                ? Duration.zero
                : const Duration(milliseconds: 200),
            themeAnimationCurve: Curves.easeOutCubic,
            theme: appTheme.lightTheme,
            darkTheme: appTheme.darkTheme,
            themeMode: appTheme.mode,
            locale: appTheme.locale,
            localizationsDelegates: L10n.localizationsDelegates,
            supportedLocales: L10n.supportedLocales,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations:
                      appTheme.reduceMotion ||
                      MediaQuery.disableAnimationsOf(context),
                ),
                child: WebAppFrame(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ExcludeFocus(
                        excluding: _checkingLock || _locked,
                        child: ExcludeSemantics(
                          excluding: _checkingLock || _locked,
                          child: Column(
                            children: [
                              const PWAInstallBanner(),
                              const IosHomeBanner(),
                              const OfflineIndicator(),
                              Expanded(child: child ?? const SizedBox.shrink()),
                            ],
                          ),
                        ),
                      ),
                      if (_checkingLock)
                        const ColoredBox(
                          key: Key('lock_checking'),
                          color: Colors.black,
                        )
                      else if (_locked)
                        LockScreen(
                          onUnlocked: () => setState(() => _locked = false),
                        ),
                    ],
                  ),
                ),
              );
            },
            home: widget.oobeComplete
                ? DiaryHomeScreen(
                    openNewEntry:
                        DiaryWidgetService.isNewEntryDeepLink(
                          widget.launchUri,
                        ) ||
                        (kIsWeb &&
                            pwaShortcut(Uri.parse(widget.launchUri ?? '')) ==
                                PwaShortcut.newEntry),
                    openSearch:
                        kIsWeb &&
                        pwaShortcut(Uri.parse(widget.launchUri ?? '')) ==
                            PwaShortcut.search,
                  )
                : const OobeScreen(),
          );
        },
      ),
    );
  }
}
