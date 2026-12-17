import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

class LiquidGlassTheme extends ThemeExtension<LiquidGlassTheme> {
  const LiquidGlassTheme({
    required this.canvasGradient,
    required this.sheetBackground,
    required this.cardBackground,
    required this.glassFill,
    required this.glassBorderTop,
    required this.glassBorderBottom,
    required this.glassShadow,
    required this.sheetRadius,
    required this.cardRadius,
    required this.innerBoxRadius,
    required this.pillRadius,
  });

  final LinearGradient canvasGradient;
  final Color sheetBackground;
  final Color cardBackground;
  final Color glassFill;
  final Color glassBorderTop;
  final Color glassBorderBottom;
  final List<BoxShadow> glassShadow;
  final double sheetRadius;
  final double cardRadius;
  final double innerBoxRadius;
  final double pillRadius;

  static const defaultSheetRadius = 30.0;
  static const defaultCardRadius = 22.0;
  static const defaultInnerBoxRadius = 18.0;
  static const defaultPillRadius = 999.0;

  factory LiquidGlassTheme.from(Color accent, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final hsl = HSLColor.fromColor(accent);
    final pastel = hsl
        .withSaturation((hsl.saturation * 0.35).clamp(0.0, 1.0))
        .withLightness(isDark ? 0.22 : 0.94)
        .toColor();
    final wash = hsl
        .withSaturation((hsl.saturation * 0.22).clamp(0.0, 1.0))
        .withLightness(isDark ? 0.16 : 0.97)
        .toColor();
    return LiquidGlassTheme(
      canvasGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [pastel, wash],
      ),
      sheetBackground: Color.alphaBlend(
        accent.withValues(alpha: isDark ? 0.18 : 0.10),
        isDark ? const Color(0xFF1A222B) : const Color(0xFFF7FBFD),
      ),
      cardBackground: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.white.withValues(alpha: 0.90),
      glassFill: isDark
          ? Colors.white.withValues(alpha: 0.12)
          : Colors.white.withValues(alpha: 0.55),
      glassBorderTop: Colors.white.withValues(alpha: isDark ? 0.28 : 0.72),
      glassBorderBottom: Colors.white.withValues(alpha: isDark ? 0.08 : 0.22),
      glassShadow: [
        BoxShadow(
          color: accent.withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
      sheetRadius: defaultSheetRadius,
      cardRadius: defaultCardRadius,
      innerBoxRadius: defaultInnerBoxRadius,
      pillRadius: defaultPillRadius,
    );
  }

  static LiquidGlassTheme of(BuildContext context) {
    return Theme.of(context).extension<LiquidGlassTheme>() ??
        LiquidGlassTheme.from(
          Theme.of(context).colorScheme.primary,
          Theme.of(context).brightness,
        );
  }

  @override
  LiquidGlassTheme copyWith({
    LinearGradient? canvasGradient,
    Color? sheetBackground,
    Color? cardBackground,
    Color? glassFill,
    Color? glassBorderTop,
    Color? glassBorderBottom,
    List<BoxShadow>? glassShadow,
    double? sheetRadius,
    double? cardRadius,
    double? innerBoxRadius,
    double? pillRadius,
  }) {
    return LiquidGlassTheme(
      canvasGradient: canvasGradient ?? this.canvasGradient,
      sheetBackground: sheetBackground ?? this.sheetBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      glassFill: glassFill ?? this.glassFill,
      glassBorderTop: glassBorderTop ?? this.glassBorderTop,
      glassBorderBottom: glassBorderBottom ?? this.glassBorderBottom,
      glassShadow: glassShadow ?? this.glassShadow,
      sheetRadius: sheetRadius ?? this.sheetRadius,
      cardRadius: cardRadius ?? this.cardRadius,
      innerBoxRadius: innerBoxRadius ?? this.innerBoxRadius,
      pillRadius: pillRadius ?? this.pillRadius,
    );
  }

  @override
  LiquidGlassTheme lerp(ThemeExtension<LiquidGlassTheme>? other, double t) {
    if (other is! LiquidGlassTheme) return this;
    return LiquidGlassTheme(
      canvasGradient: LinearGradient.lerp(
        canvasGradient,
        other.canvasGradient,
        t,
      )!,
      sheetBackground: Color.lerp(sheetBackground, other.sheetBackground, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorderTop: Color.lerp(glassBorderTop, other.glassBorderTop, t)!,
      glassBorderBottom: Color.lerp(
        glassBorderBottom,
        other.glassBorderBottom,
        t,
      )!,
      glassShadow: BoxShadow.lerpList(glassShadow, other.glassShadow, t) ??
          glassShadow,
      sheetRadius: lerpDouble(sheetRadius, other.sheetRadius, t) ?? sheetRadius,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      innerBoxRadius:
          lerpDouble(innerBoxRadius, other.innerBoxRadius, t) ?? innerBoxRadius,
      pillRadius: lerpDouble(pillRadius, other.pillRadius, t) ?? pillRadius,
    );
  }
}
