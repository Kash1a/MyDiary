import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class CustomThemePicker extends StatefulWidget {
  const CustomThemePicker({super.key});

  @override
  State<CustomThemePicker> createState() => _CustomThemePickerState();
}

class _CustomThemePickerState extends State<CustomThemePicker> {
  late double _hue;
  late double _saturation;
  late double _lightness;

  Color get _previewColor =>
      HSLColor.fromAHSL(1.0, _hue, _saturation, _lightness).toColor();

  @override
  void initState() {
    super.initState();
    final hsl = HSLColor.fromColor(context.read<AppTheme>().customSeed);
    _hue = hsl.hue;
    _saturation = hsl.saturation;
    _lightness = hsl.lightness;
  }

  void _applyHslFromColor(Color color) {
    final hsl = HSLColor.fromColor(color);
    setState(() {
      _hue = hsl.hue;
      _saturation = hsl.saturation;
      _lightness = hsl.lightness;
    });
    context.read<AppTheme>().setCustomSeed(_previewColor);
  }

  void _commitPreview() {
    context.read<AppTheme>().setCustomSeed(_previewColor);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final preview = _previewColor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PresetSwatchRow(
            selectedArgb: preview.toARGB32(),
            onSelect: _applyHslFromColor,
          ),
          const SizedBox(height: 22),
          IndependentHslSliders(
            value: HSLColor.fromAHSL(1.0, _hue, _saturation, _lightness),
            onChanged: (hsl) {
              setState(() {
                _hue = hsl.hue;
                _saturation = hsl.saturation;
                _lightness = hsl.lightness;
              });
              _commitPreview();
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: preview,
                foregroundColor: AppTheme.onColor(preview),
              ),
              onPressed: () {
                _commitPreview();
                Navigator.pop(context);
              },
              child: Text(l10n.applyLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class PresetSwatchRow extends StatelessWidget {
  const PresetSwatchRow({
    super.key,
    required this.selectedArgb,
    required this.onSelect,
    this.swatchKeyPrefix,
  });

  final int selectedArgb;
  final ValueChanged<Color> onSelect;
  final String? swatchKeyPrefix;

  static const _maxSwatchSize = 36.0;
  static const _minSwatchSize = 22.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = AppTheme.customSeedPresets.length;
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : _maxSwatchSize * count;
        final size = (width / count)
            .clamp(_minSwatchSize, _maxSwatchSize)
            .toDouble();
        return SizedBox(
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < count; i++)
                ColorSwatchPicker(
                  key: swatchKeyPrefix == null
                      ? null
                      : Key('$swatchKeyPrefix$i'),
                  color: AppTheme.customSeedPresets[i],
                  selected: AppTheme.customSeedPresets[i].toARGB32() ==
                      selectedArgb,
                  size: size,
                  onTap: () => onSelect(AppTheme.customSeedPresets[i]),
                ),
            ],
          ),
        );
      },
    );
  }
}

class ColorSwatchPicker extends StatelessWidget {
  const ColorSwatchPicker({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
    this.size = 36,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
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

class IndependentHslSliders extends StatelessWidget {
  const IndependentHslSliders({super.key, required this.value, required this.onChanged});

  static const satLightMin = 0.02;
  static const satLightMax = 0.98;

  final HSLColor value;
  final ValueChanged<HSLColor> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HslSlider(
          key: const Key('hsl_slider_hue'),
          label: l10n.hueLabel,
          value: value.hue,
          max: 360,
          onChanged: (v) => onChanged(value.withHue(v)),
        ),
        const SizedBox(height: 10),
        HslSlider(
          key: const Key('hsl_slider_saturation'),
          label: l10n.saturationLabel,
          value: value.saturation,
          min: satLightMin,
          max: satLightMax,
          onChanged: (v) => onChanged(value.withSaturation(v)),
        ),
        const SizedBox(height: 10),
        HslSlider(
          key: const Key('hsl_slider_lightness'),
          label: l10n.lightnessLabel,
          value: value.lightness,
          min: satLightMin,
          max: satLightMax,
          onChanged: (v) => onChanged(value.withLightness(v)),
        ),
      ],
    );
  }
}

class HslSlider extends StatelessWidget {
  const HslSlider({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    this.min = 0,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontFamily: AppTheme.fontFamily)),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
