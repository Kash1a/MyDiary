import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/models/appearance_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('appearance persists and reset restores the default', () async {
    final theme = AppTheme();
    expect(theme.appearance.background.type, BackgroundType.theme);
    await theme.setAppearance(
      const AppearanceConfig(
        background: BackgroundConfig(type: BackgroundType.solid, preset: 1),
      ),
    );
    final restored = AppTheme();
    await restored.loadFromPrefs();
    expect(restored.appearance.background.type, BackgroundType.solid);
    expect(restored.appearance.background.preset, 1);
    await restored.setAppearance(const AppearanceConfig());
    final reset = AppTheme();
    await reset.loadFromPrefs();
    expect(reset.appearance.background.type, BackgroundType.theme);
  });

  test('invalid appearance data falls back to default', () async {
    SharedPreferences.setMockInitialValues({'appearance_config': 'invalid'});
    final theme = AppTheme();
    await theme.loadFromPrefs();
    expect(theme.appearance.background.type, BackgroundType.theme);
  });

  test('reduce motion defaults off and persists across reload', () async {
    final theme = AppTheme();
    expect(theme.reduceMotion, isFalse);
    await theme.setReduceMotion(true);
    final reloaded = AppTheme();
    await reloaded.loadFromPrefs();
    expect(reloaded.reduceMotion, isTrue);
  });

  test('tokens match SPEC 3.1 initial values', () {
    final theme = AppTheme();
    expect(AppTheme.takiSkyAccent, const Color(0xFF4A90E2));
    expect(AppTheme.takiSkyAccentGradient, const Color(0xFF7BB8F7));
    expect(AppTheme.mitsuhaCoralAccent, const Color(0xFFE87A90));
    expect(AppTheme.mitsuhaCoralAccentGradient, const Color(0xFFF29CB0));
    expect(AppTheme.surface, const Color(0xFFFFFFFF));
    expect(AppTheme.listBackgroundTaki, const Color(0xFFF4F7FA));
    expect(AppTheme.listBackgroundMitsuha, const Color(0xFFFDF4F6));
    expect(AppTheme.hairlineTaki, const Color(0xFFE3ECF5));
    expect(AppTheme.hairlineMitsuha, const Color(0xFFF3DDE2));
    expect(AppTheme.textPrimary, const Color(0xFF2C3E50));
    expect(AppTheme.textSecondary, const Color(0xFF8A99A8));
    expect(theme.currentThemeId, 'taki_sky');
  });

  test('setThemeId switches palette and notifies listeners', () {
    final theme = AppTheme();
    var notified = false;
    theme.addListener(() => notified = true);

    theme.setThemeId('mitsuha_coral');
    expect(theme.currentThemeId, 'mitsuha_coral');
    expect(theme.listBackground, AppTheme.listBackgroundMitsuha);
    expect(theme.hairline, AppTheme.hairlineMitsuha);
    expect(notified, isTrue);

    theme.setThemeId('taki_sky');
    expect(theme.listBackground, AppTheme.listBackgroundTaki);
  });

  test('setThemeId rejects unknown theme id', () {
    final theme = AppTheme();
    expect(() => theme.setThemeId('unknown'), throwsArgumentError);
  });

  test('setThemeId and setLanguage persist to SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final theme = AppTheme();
    theme.setThemeId('mitsuha_coral');
    theme.setLanguage('ja');
    await Future<void>.delayed(Duration.zero);
    final sp = await SharedPreferences.getInstance();
    expect(sp.getString('theme_id'), 'mitsuha_coral');
    expect(sp.getString('language'), 'ja');
  });

  test('toggleTheme switches mode and notifies', () {
    final theme = AppTheme();
    expect(theme.mode, ThemeMode.light);
    theme.toggleTheme();
    expect(theme.mode, ThemeMode.dark);
    theme.toggleTheme();
    expect(theme.mode, ThemeMode.light);
  });

  test('custom seed persists and drives ColorScheme contrast', () async {
    SharedPreferences.setMockInitialValues({});
    final theme = AppTheme();
    await theme.setCustomSeed(const Color(0xFF112233));
    expect(theme.currentThemeId, 'custom');
    expect(theme.accent, const Color(0xFF112233));
    expect(theme.onAccent, Colors.white);
    final reloaded = AppTheme();
    await reloaded.loadFromPrefs();
    expect(reloaded.currentThemeId, 'custom');
    expect(reloaded.customSeed, const Color(0xFF112233));
    expect(
      ThemeData.estimateBrightnessForColor(reloaded.accent),
      Brightness.dark,
    );
    expect(reloaded.lightTheme.colorScheme.primary, isNotNull);
  });

  test('loadFromPrefs restores theme and language', () async {
    SharedPreferences.setMockInitialValues({
      'theme_id': 'mitsuha_coral',
      'language': 'en',
      'theme_mode': 'dark',
    });
    final theme = AppTheme();
    await theme.loadFromPrefs();
    expect(theme.currentThemeId, 'mitsuha_coral');
    expect(theme.language, 'en');
    expect(theme.mode, ThemeMode.dark);
  });
}
