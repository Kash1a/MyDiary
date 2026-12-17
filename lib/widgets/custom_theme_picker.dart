import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class CustomThemePicker extends StatelessWidget {
  const CustomThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final l10n = AppLocalizations.of(context);
    final hsl = HSLColor.fromColor(theme.customSeed);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final color in AppTheme.customSeedPresets)
                _Swatch(
                  color: color,
                  selected: color.toARGB32() == theme.customSeed.toARGB32(),
                  onTap: () => theme.setCustomSeed(color),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _HslSlider(
            label: l10n.hueLabel,
            value: hsl.hue,
            max: 360,
            onChanged: (v) => theme.setCustomSeed(hsl.withHue(v).toColor()),
          ),
          _HslSlider(
            label: l10n.saturationLabel,
            value: hsl.saturation,
            max: 1,
            onChanged: (v) =>
                theme.setCustomSeed(hsl.withSaturation(v).toColor()),
          ),
          _HslSlider(
            label: l10n.lightnessLabel,
            value: hsl.lightness,
            max: 1,
            onChanged: (v) =>
                theme.setCustomSeed(hsl.withLightness(v).toColor()),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColoredBox(
              color: theme.accent,
              child: SizedBox(
                height: 44,
                width: double.infinity,
                child: Center(
                  child: Text(
                    'Aa',
                    style: TextStyle(
                      color: theme.onAccent,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Colors.white : Colors.black26,
              width: selected ? 3 : 1,
            ),
          ),
          child: selected
              ? Icon(Icons.check, size: 18, color: AppTheme.onColor(color))
              : null,
        ),
      ),
    );
  }
}

class _HslSlider extends StatelessWidget {
  const _HslSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontFamily: AppTheme.fontFamily)),
        Slider(
          value: value.clamp(0, max),
          max: max,
          onChanged: (v) => onChanged(max > 1 ? v : v.clamp(0.02, 0.98)),
        ),
      ],
    );
  }
}
