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
  late HSLColor _hsl1;
  late HSLColor _hsl2;
  bool _editingStart = true;

  @override
  void initState() {
    super.initState();
    _hsl1 = HSLColor.fromColor(widget.start);
    _hsl2 = HSLColor.fromColor(widget.end);
  }

  HSLColor get _active => _editingStart ? _hsl1 : _hsl2;

  Color get _startColor => _hsl1.toColor();
  Color get _endColor => _hsl2.toColor();

  void _setActive(HSLColor hsl) {
    setState(() {
      if (_editingStart) {
        _hsl1 = hsl;
      } else {
        _hsl2 = hsl;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                  colors: [_startColor, _endColor],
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
                  color: _startColor,
                  selected: _editingStart,
                  onTap: () => setState(() => _editingStart = true),
                ),
              ),
              IconButton(
                key: const Key('gradient_swap'),
                tooltip: l10n.gradientSwap,
                onPressed: () => setState(() {
                  final previous = _hsl1;
                  _hsl1 = _hsl2;
                  _hsl2 = previous;
                }),
                icon: const Icon(Icons.swap_horiz),
              ),
              Expanded(
                child: _StopChip(
                  label: l10n.gradientColorEnd,
                  color: _endColor,
                  selected: !_editingStart,
                  onTap: () => setState(() => _editingStart = false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PresetSwatchRow(
            selectedArgb: _active.toColor().toARGB32(),
            onSelect: (color) => _setActive(HSLColor.fromColor(color)),
            swatchKeyPrefix: 'gradient_color_preset_',
          ),
          const SizedBox(height: 12),
          IndependentHslSliders(
            value: _active,
            onChanged: _setActive,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                widget.onApply(_startColor, _endColor);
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
