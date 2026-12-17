import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'custom_theme_picker.dart';

class CustomGradientPicker extends StatefulWidget {
  const CustomGradientPicker({
    super.key,
    required this.start,
    required this.end,
    required this.onApply,
  });

  final Color start;
  final Color end;
  final void Function(Color start, Color end) onApply;

  @override
  State<CustomGradientPicker> createState() => _CustomGradientPickerState();
}

class _CustomGradientPickerState extends State<CustomGradientPicker> {
  late Color _start = widget.start;
  late Color _end = widget.end;
  bool _editingStart = true;

  Color get _active => _editingStart ? _start : _end;

  void _setActive(Color color) {
    setState(() {
      if (_editingStart) {
        _start = color;
      } else {
        _end = color;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hsl = HSLColor.fromColor(_active);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: AppTheme.backgroundPreviewHeight,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_start, _end],
                ),
              ),
              child: Center(child: Text(l10n.backgroundPreview)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StopChip(
                  label: l10n.gradientColorStart,
                  color: _start,
                  selected: _editingStart,
                  onTap: () => setState(() => _editingStart = true),
                ),
              ),
              IconButton(
                tooltip: l10n.gradientSwap,
                onPressed: () => setState(() {
                  final previous = _start;
                  _start = _end;
                  _end = previous;
                }),
                icon: const Icon(Icons.swap_horiz),
              ),
              Expanded(
                child: _StopChip(
                  label: l10n.gradientColorEnd,
                  color: _end,
                  selected: !_editingStart,
                  onTap: () => setState(() => _editingStart = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < AppTheme.customSeedPresets.length; i++)
                ColorSwatchPicker(
                  key: Key('gradient_color_preset_$i'),
                  color: AppTheme.customSeedPresets[i],
                  selected:
                      AppTheme.customSeedPresets[i].toARGB32() ==
                      _active.toARGB32(),
                  onTap: () => _setActive(AppTheme.customSeedPresets[i]),
                ),
            ],
          ),
          const SizedBox(height: 12),
          HslSlider(
            label: l10n.hueLabel,
            value: hsl.hue,
            max: 360,
            onChanged: (v) => _setActive(hsl.withHue(v).toColor()),
          ),
          HslSlider(
            label: l10n.saturationLabel,
            value: hsl.saturation,
            max: 1,
            onChanged: (v) => _setActive(hsl.withSaturation(v).toColor()),
          ),
          HslSlider(
            label: l10n.lightnessLabel,
            value: hsl.lightness,
            max: 1,
            onChanged: (v) => _setActive(hsl.withLightness(v).toColor()),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                widget.onApply(_start, _end);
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

class _StopChip extends StatelessWidget {
  const _StopChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Colors.white : Colors.black26,
                  width: selected ? 2 : 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(child: Text(label)),
          ],
        ),
      ),
    );
  }
}
