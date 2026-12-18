import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/appearance_config.dart';
import '../services/diary_widget_service.dart';
import 'liquid_glass_theme.dart';

/// Single source of truth for colors, gradients, fonts and spacing.
///
/// Color values are the initial palette values, calibrated
/// against reference frame R1 (`screenshot/s_0.png`, teal/cyan tone).
class AppTheme extends ChangeNotifier {
  // --- Taki Sky Blue (default) ---
  static const Color takiSkyAccent = Color(0xFF4A90E2);
  static const Color takiSkyAccentGradient = Color(0xFF7BB8F7);
  static const Color listBackgroundTaki = Color(0xFFF4F7FA);
  static const Color hairlineTaki = Color(0xFFE3ECF5);

  // --- Mitsuha Coral (from original app) ---
  static const Color mitsuhaCoralAccent = Color(0xFFE87A90);
  static const Color mitsuhaCoralAccentGradient = Color(0xFFF29CB0);
  static const Color listBackgroundMitsuha = Color(0xFFFDF4F6);
  static const Color hairlineMitsuha = Color(0xFFF3DDE2);

  static const backgroundColors = [
    Color(0xFFF2F6F4),
    Color(0xFFFFF2E8),
    Color(0xFFEAF3FA),
    Color(0xFFF6EFF4),
  ];
  static const backgroundGradients = [
    [Color(0xFFE4F2F7), Color(0xFFF8F4E9)],
    [Color(0xFFFBE6E8), Color(0xFFFFF4E3)],
    [Color(0xFFE5F2EA), Color(0xFFF5F2E8)],
    [Color(0xFFEDE9F8), Color(0xFFE5F3F6)],
  ];
  static const backgroundGradientDarkOpacity = 0.72;
  static const backgroundPreviewHeight = 120.0;
  static const backgroundOverlayLight = Color(0xFFFFFFFF);
  static const backgroundOverlayDark = Color(0xFF1A222B);

  // --- Shared tokens ---
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF2C3E50);
  static const Color textSecondary = Color(0xFF8A99A8);

  static const double diaryContentHorizontalPadding = 32;
  static const double diaryHeaderHorizontalPadding = 16;
  static const String fontFamily = 'M PLUS Rounded 1c';

  static double inputFontSize(double size) =>
      kIsWeb && size < 16 ? 16 : size;

  static const List<String> themeIds = ['taki_sky', 'mitsuha_coral', 'custom'];
  static const Color defaultCustomSeed = Color(0xFF5B8DEF);
  static const List<Color> customSeedPresets = [
    Color(0xFF4A90E2),
    Color(0xFFE87A90),
    Color(0xFF2BBBAD),
    Color(0xFF7C5CFF),
    Color(0xFFE6A817),
    Color(0xFF3D8B40),
    Color(0xFFD45A2A),
    Color(0xFF1F6FEB),
  ];

  static const List<String> languageIds = ['vi', 'en', 'ja'];

  ThemeMode mode = ThemeMode.light;
  String currentThemeId = 'taki_sky';
  Color customSeed = defaultCustomSeed;
  String language = 'vi';
  bool reduceMotion = false;
  AppearanceConfig appearance = const AppearanceConfig();

  Future<void> setAppearance(AppearanceConfig value) async {
    appearance = value;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setString('appearance_config', value.encode());
    await _publishWidgetAppearance();
  }

  (Color, Color)? get widgetSurfaceColors {
    final bg = appearance.background;
    switch (bg.type) {
      case BackgroundType.solid:
        final color =
            backgroundColors[bg.preset % backgroundColors.length];
        return (color, color);
      case BackgroundType.gradient:
        final colors = bg.preset == backgroundGradients.length
            ? [Color(bg.gradientStart), Color(bg.gradientEnd)]
            : backgroundGradients[bg.preset % backgroundGradients.length];
        return (colors.first, colors.last);
      case BackgroundType.theme:
      case BackgroundType.image:
        return null;
    }
  }

  Future<void> _publishWidgetAppearance() {
    final surface = widgetSurfaceColors;
    return DiaryWidgetService().publishAppearance(
      accent: accent,
      isDark: mode == ThemeMode.dark,
      surface: surface?.$1,
      surfaceEnd: surface?.$2,
    );
  }

  // Calendar transition tokens.
  static const monthTransitionDuration = Duration(milliseconds: 320);
  static const monthSlideFraction = 0.12;
  static const monthSwipeThreshold = 40.0;
  static const pageCurlExtent = 72.0;
  static const pageCurlShadowOpacity = 0.16;
  static const sheetRadius = LiquidGlassTheme.defaultSheetRadius;
  static const photoRadius = LiquidGlassTheme.defaultInnerBoxRadius;

  Locale get locale => Locale(language);

  Color get accent {
    if (currentThemeId == 'mitsuha_coral') return mitsuhaCoralAccent;
    if (currentThemeId == 'custom') return customSeed;
    return takiSkyAccent;
  }

  Color get accentGradient {
    if (currentThemeId == 'mitsuha_coral') return mitsuhaCoralAccentGradient;
    if (currentThemeId == 'custom') {
      final hsl = HSLColor.fromColor(customSeed);
      return hsl
          .withLightness((hsl.lightness + 0.12).clamp(0.0, 1.0))
          .toColor();
    }
    return takiSkyAccentGradient;
  }

  Color get listBackground => currentThemeId == 'mitsuha_coral'
      ? listBackgroundMitsuha
      : listBackgroundTaki;

  Color get hairline =>
      currentThemeId == 'mitsuha_coral' ? hairlineMitsuha : hairlineTaki;

  Color get onAccent =>
      ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
      ? Colors.white
      : const Color(0xFF1A222B);

  static Color onColor(Color background) =>
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? Colors.white
      : const Color(0xFF1A222B);

  Future<void> loadFromPrefs() async {
    final sp = await SharedPreferences.getInstance();
    appearance = AppearanceConfig.decode(sp.getString('appearance_config'));
    final storedCustom = sp.getInt('custom_seed_argb');
    if (storedCustom != null) {
      customSeed = Color(storedCustom);
    }
    final themeId = sp.getString('theme_id');
    if (themeId != null && themeIds.contains(themeId)) {
      currentThemeId = themeId;
    }
    final lang = sp.getString('language');
    if (lang != null && languageIds.contains(lang)) {
      language = lang;
    }
    reduceMotion = sp.getBool('reduce_motion') ?? false;
    final storedMode = sp.getString('theme_mode');
    if (storedMode == 'dark') {
      mode = ThemeMode.dark;
    } else if (storedMode == 'light') {
      mode = ThemeMode.light;
    }
    notifyListeners();
    unawaited(_publishWidgetAppearance());
  }

  void setThemeId(String id) {
    if (!themeIds.contains(id)) {
      throw ArgumentError.value(id, 'id', 'Unknown theme id');
    }
    if (currentThemeId == id) return;
    currentThemeId = id;
    notifyListeners();
    SharedPreferences.getInstance().then((sp) async {
      await sp.setString('theme_id', id);
      await _publishWidgetAppearance();
    });
  }

  Future<void> setCustomSeed(Color color) async {
    customSeed = color;
    if (currentThemeId != 'custom') {
      currentThemeId = 'custom';
    }
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setInt('custom_seed_argb', color.toARGB32());
    await sp.setString('theme_id', 'custom');
    await _publishWidgetAppearance();
  }

  void setLanguage(String code) {
    if (!languageIds.contains(code)) {
      throw ArgumentError.value(code, 'code', 'Unknown language');
    }
    if (language == code) return;
    language = code;
    notifyListeners();
    DiaryWidgetService().publishLanguage(code);
  }

  Future<void> setReduceMotion(bool value) async {
    reduceMotion = value;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('reduce_motion', value);
  }

  void toggleTheme() {
    mode = mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    SharedPreferences.getInstance().then((sp) async {
      await sp.setString(
        'theme_mode',
        mode == ThemeMode.dark ? 'dark' : 'light',
      );
      await _publishWidgetAppearance();
    });
  }

  ThemeData get lightTheme => _build(Brightness.light);
  ThemeData get darkTheme => _build(Brightness.dark);

  ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    );
    final barBg = isDark ? scheme.surface : accent;
    final barFg = onColor(barBg);
    return ThemeData(
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? scheme.surface : listBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: barBg,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 22,
          color: scheme.onSurface,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface),
        actionsIconTheme: IconThemeData(color: scheme.onSurface),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        elevation: 0,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: barFg,
        unselectedLabelColor: barFg.withValues(alpha: 0.86),
        indicatorColor: barFg,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? Colors.white12 : hairline,
        thickness: 0.5,
      ),
      extensions: [LiquidGlassTheme.from(accent, brightness)],
    );
  }
}
