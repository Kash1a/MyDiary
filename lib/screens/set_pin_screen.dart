import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pin_keypad.dart';

enum PinSetupMode { create, change, remove }

enum PinMenuChoice { create, change, remove }

enum PinMenuResult { create, change, remove, noPin, alreadySet }

PinMenuResult resolvePinMenu(bool hasPin, PinMenuChoice choice) {
  if (!hasPin) {
    return choice == PinMenuChoice.create
        ? PinMenuResult.create
        : PinMenuResult.noPin;
  }
  switch (choice) {
    case PinMenuChoice.create:
      return PinMenuResult.alreadySet;
    case PinMenuChoice.change:
      return PinMenuResult.change;
    case PinMenuChoice.remove:
      return PinMenuResult.remove;
  }
}

enum _PinStep { current, neu, confirm }

class SetPinScreen extends StatefulWidget {
  const SetPinScreen({super.key, this.mode = PinSetupMode.create});

  final PinSetupMode mode;

  @override
  State<SetPinScreen> createState() => _SetPinScreenState();
}

class _SetPinScreenState extends State<SetPinScreen> {
  late _PinStep _step;
  String _buffer = '';
  String _first = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _step = widget.mode == PinSetupMode.create ? _PinStep.neu : _PinStep.current;
  }

  int get _dotCount {
    if (_step == _PinStep.confirm) return _first.length.clamp(4, 6);
    if (_step == _PinStep.current) {
      return (context.read<AuthService>().pinLength ?? 4).clamp(4, 6);
    }
    return 6;
  }

  bool get _canSubmit {
    if (_step == _PinStep.neu) return _buffer.length >= 4;
    return _buffer.length >= _dotCount;
  }

  void _digit(String d) {
    if (_buffer.length >= 6) return;
    setState(() {
      _buffer += d;
      _error = null;
    });
  }

  void _backspace() {
    if (_buffer.isEmpty) return;
    setState(() => _buffer = _buffer.substring(0, _buffer.length - 1));
  }

  void _clear() {
    if (_buffer.isEmpty) return;
    setState(() => _buffer = '');
  }

  Future<void> _submit() async {
    if (!_canSubmit) {
      await HapticFeedback.lightImpact();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final auth = context.read<AuthService>();

    if (_step == _PinStep.current) {
      final ok = await auth.verifyPin(_buffer);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _error = l10n.incorrectPin;
          _buffer = '';
        });
        return;
      }
      if (widget.mode == PinSetupMode.remove) {
        await auth.clearPin();
        if (!mounted) return;
        Navigator.pop(context);
        return;
      }
      setState(() {
        _step = _PinStep.neu;
        _buffer = '';
        _error = null;
      });
      return;
    }

    if (_step == _PinStep.neu) {
      if (_buffer.length < 4 ||
          _buffer.length > 6 ||
          !RegExp(r'^\d+$').hasMatch(_buffer)) {
        setState(() => _error = l10n.pinLengthError);
        return;
      }
      setState(() {
        _first = _buffer;
        _buffer = '';
        _step = _PinStep.confirm;
        _error = null;
      });
      return;
    }

    if (_buffer != _first) {
      setState(() {
        _error = l10n.pinMismatch;
        _buffer = '';
      });
      return;
    }
    final ok = await auth.setPin(_buffer);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = l10n.pinLengthError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = switch (widget.mode) {
      PinSetupMode.create => l10n.createPin,
      PinSetupMode.change => l10n.changePin,
      PinSetupMode.remove => l10n.removePin,
    };
    final prompt = switch (_step) {
      _PinStep.current => l10n.currentPin,
      _PinStep.neu => l10n.newPin,
      _PinStep.confirm => l10n.confirmPin,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Text(
              l10n.pinTitle,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              prompt,
              key: Key(switch (_step) {
                _PinStep.current => 'current_pin_field',
                _PinStep.neu => 'set_pin_field',
                _PinStep.confirm => 'confirm_pin_field',
              }),
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            PinDots(length: _dotCount, filled: _buffer.length),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            const Spacer(),
            PinKeypad(
              onDigit: _digit,
              onBackspace: _backspace,
              onBackspaceLongPress: _clear,
              onSubmit: _submit,
              submitEnabled: _canSubmit,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
