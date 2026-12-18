import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pin_keypad.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.onUnlocked,
    this.onFactoryReset,
    this.showForgotPin,
  });

  final VoidCallback onUnlocked;
  final Future<void> Function()? onFactoryReset;
  final bool? showForgotPin;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _error;
  bool _hasPasskey = false;
  bool _passkeyBusy = false;
  bool _bioAvailable = false;
  bool _bioBusy = false;
  Timer? _lockoutTicker;

  int get _needed {
    final n = context.read<AuthService>().pinLength ?? 4;
    return n.clamp(4, 6);
  }

  AuthService get _auth => context.read<AuthService>();

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthService>();
    if (auth.supportsPasskey) {
      auth.hasPasskey().then((value) {
        if (mounted) setState(() => _hasPasskey = value);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncLockoutTicker();
      _maybeAutoBiometric();
    });
  }

  @override
  void dispose() {
    _lockoutTicker?.cancel();
    super.dispose();
  }

  void _syncLockoutTicker() {
    _lockoutTicker?.cancel();
    if (!_auth.isLocked) return;
    _lockoutTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_auth.isLocked) {
        _lockoutTicker?.cancel();
        _error = null;
      }
    });
  }

  Future<void> _maybeAutoBiometric() async {
    final available = await _auth.isBiometricAvailable();
    if (!mounted) return;
    setState(() => _bioAvailable = available);
    if (available && !_auth.isLocked && !_auth.biometricLocked) {
      await _bio();
    }
  }

  Future<void> _passkey() async {
    setState(() => _passkeyBusy = true);
    final ok = await context.read<AuthService>().authenticatePasskey();
    if (!mounted) return;
    setState(() {
      _passkeyBusy = false;
      _error = ok ? null : 'Passkey không khả dụng. Hãy thử lại hoặc dùng PIN.';
    });
    if (ok) widget.onUnlocked();
  }

  void _digit(String d) {
    if (_auth.isLocked) return;
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _backspace() {
    if (_auth.isLocked || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _clear() {
    if (_auth.isLocked || _pin.isEmpty) return;
    setState(() => _pin = '');
  }

  Future<void> _submit() async {
    if (_auth.isLocked) return;
    if (_pin.length < _needed) {
      await HapticFeedback.lightImpact();
      return;
    }
    final ok = await context.read<AuthService>().verifyPin(_pin);
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      final auth = _auth;
      setState(() {
        _pin = '';
        if (auth.isLocked) {
          _error = AppLocalizations.of(context)
              .lockoutTryAgain(auth.lockoutRemaining.inSeconds);
          _syncLockoutTicker();
        } else {
          _error = AppLocalizations.of(context).incorrectPin;
        }
      });
    }
  }

  Future<void> _bio() async {
    if (_bioBusy || _auth.isLocked || _auth.biometricLocked) return;
    setState(() => _bioBusy = true);
    final ok = await _auth.authenticateBiometric();
    if (!mounted) return;
    setState(() {
      _bioBusy = false;
      _bioAvailable = !_auth.biometricLocked && _auth.supportsBiometric;
      if (!ok && _auth.biometricLocked) {
        _error = AppLocalizations.of(context).usePinInstead;
      }
    });
    if (ok) widget.onUnlocked();
  }

  Future<void> _forgotPin() async {
    final l10n = AppLocalizations.of(context);
    final supported = await _auth.isDeviceCredentialAvailable();
    if (!mounted) return;
    if (supported) {
      final ok = await _auth.authenticateDeviceCredential(
        localizedReason: l10n.deviceUnlockReason,
      );
      if (!mounted) return;
      if (ok) {
        await _auth.clearPin();
        widget.onUnlocked();
      }
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => _NoDeviceLockDialog(
        onFactoryReset: () async {
          final reset = widget.onFactoryReset;
          if (reset != null) {
            await reset();
          } else {
            await _defaultFactoryReset();
          }
          if (!mounted) return;
          widget.onUnlocked();
        },
        l10n: l10n,
      ),
    );
  }

  Future<void> _defaultFactoryReset() async {
    DatabaseService? db;
    try {
      db = context.read<DatabaseService>();
    } catch (_) {}
    await _auth.clearPin();
    if (db != null) {
      await db.wipeAll();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final locked = auth.isLocked;
    final showBio =
        _bioAvailable && !auth.biometricLocked && !locked && auth.supportsBiometric;
    final l10n = AppLocalizations.of(context);
    final message = locked
        ? l10n.lockoutTryAgain(auth.lockoutRemaining.inSeconds)
        : _error;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Text(
              l10n.pinTitle,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            PinDots(length: _needed, filled: _pin.length),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(message, style: const TextStyle(color: Colors.red)),
              ),
            const Spacer(),
            PinKeypad(
              onDigit: _digit,
              onBackspace: _backspace,
              onBackspaceLongPress: _clear,
              onSubmit: _submit,
              submitEnabled: _pin.length >= _needed && !locked,
              onBiometric: showBio ? _bio : null,
              enabled: !locked,
            ),
            if (_hasPasskey)
              TextButton(
                key: const Key('unlock_passkey'),
                onPressed: (_passkeyBusy || locked) ? null : _passkey,
                child: Text(l10n.passkeyLabel),
              ),
            if (widget.showForgotPin ?? (kIsWeb || auth.lockoutRound >= 3))
              TextButton(
                key: const Key('forgot_pin'),
                onPressed: _forgotPin,
                child: Text(l10n.forgotPin),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _NoDeviceLockDialog extends StatefulWidget {
  const _NoDeviceLockDialog({
    required this.onFactoryReset,
    required this.l10n,
  });

  final Future<void> Function() onFactoryReset;
  final AppLocalizations l10n;

  @override
  State<_NoDeviceLockDialog> createState() => _NoDeviceLockDialogState();
}

class _NoDeviceLockDialogState extends State<_NoDeviceLockDialog> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final word = l10n.resetAppConfirmWord;
    return AlertDialog(
      key: const Key('no_device_lock_dialog'),
      title: Text(l10n.noDeviceLockTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.noDeviceLockBody),
          const SizedBox(height: 16),
          Text(
            l10n.resetAppDeleteAll,
            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('reset_app_confirm'),
            controller: _controller,
            style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
            decoration: InputDecoration(
              hintText: l10n.resetAppConfirmHint(word),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelLabel),
        ),
        TextButton(
          key: const Key('reset_app_submit'),
          onPressed: !_busy && _controller.text.trim() == word
              ? () async {
                  setState(() => _busy = true);
                  await widget.onFactoryReset();
                  if (context.mounted) Navigator.pop(context);
                }
              : null,
          child: Text(
            l10n.resetAppDeleteAll,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ],
    );
  }
}
