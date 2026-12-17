import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.filled,
  });

  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Row(
      key: const Key('pin_dots'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? accent : Colors.transparent,
              border: Border.all(
                color: i < filled ? accent : AppTheme.textSecondary.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    this.onBackspaceLongPress,
    this.onBiometric,
    this.submitEnabled = false,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBackspaceLongPress;
  final VoidCallback onSubmit;
  final VoidCallback? onBiometric;
  final bool submitEnabled;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        if (onBiometric != null) ...[
          IconButton(
            key: const Key('pin_bio'),
            onPressed: enabled ? onBiometric : null,
            icon: Icon(Icons.fingerprint, color: accent, size: 32),
          ),
          const SizedBox(height: 8),
        ],
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final k in row)
                _DigitKey(
                  digit: k,
                  onPressed: enabled ? () => onDigit(k) : null,
                ),
            ],
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ActionKey(
              key: const Key('pin_del'),
              icon: Icons.backspace_outlined,
              onPressed: enabled ? onBackspace : null,
              onLongPress: enabled ? onBackspaceLongPress : null,
            ),
            _DigitKey(digit: '0', onPressed: enabled ? () => onDigit('0') : null),
            _ActionKey(
              key: const Key('pin_enter'),
              icon: Icons.check,
              filled: submitEnabled,
              onPressed: enabled ? onSubmit : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.digit, required this.onPressed});

  final String digit;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: Key('pin_$digit'),
      onPressed: onPressed,
      child: Text(
        digit,
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 22,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  const _ActionKey({
    super.key,
    required this.icon,
    required this.onPressed,
    this.onLongPress,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return IconButton(
      onPressed: onPressed,
      onLongPress: onLongPress,
      icon: Icon(icon, color: filled ? Colors.white : AppTheme.textPrimary),
      style: filled
          ? IconButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white)
          : null,
    );
  }
}
