import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/theme/liquid_glass_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('light and dark glass themes expose required radii', () {
    final light = LiquidGlassTheme.from(AppTheme.takiSkyAccent, Brightness.light);
    final dark = LiquidGlassTheme.from(AppTheme.takiSkyAccent, Brightness.dark);
    expect(light.sheetRadius, 30);
    expect(light.cardRadius, 22);
    expect(light.innerBoxRadius, 18);
    expect(light.pillRadius, 999);
    expect(dark.sheetRadius, 30);
    expect(dark.cardBackground.a, lessThan(light.cardBackground.a + 0.01));
  });

  test('AppTheme attaches LiquidGlassTheme extension', () {
    final theme = AppTheme();
    final ext = theme.lightTheme.extension<LiquidGlassTheme>();
    expect(ext, isNotNull);
    expect(ext!.sheetRadius, 30);
    final coral = AppTheme()..currentThemeId = 'mitsuha_coral';
    final coralExt = coral.lightTheme.extension<LiquidGlassTheme>();
    expect(coralExt, isNotNull);
    expect(coralExt!.sheetBackground, isNot(equals(ext.sheetBackground)));
  });
}
