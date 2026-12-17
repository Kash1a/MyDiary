import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _error;
  bool _hasPasskey = false;
  bool _passkeyBusy = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthService>();
    if (auth.supportsPasskey) {
      auth.hasPasskey().then((value) {
        if (mounted) setState(() => _hasPasskey = value);
      });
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

  Future<void> _digit(String d) async {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    final auth = context.read<AuthService>();
    final needed = auth.pinLength ?? 4;
    if (_pin.length >= needed) {
      final ok = await auth.verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        widget.onUnlocked();
      } else {
        setState(() {
          _error = AppLocalizations.of(context).incorrectPin;
          _pin = '';
        });
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _bio() async {
    final auth = context.read<AuthService>();
    if (await auth.authenticateBiometric()) {
      if (!mounted) return;
      widget.onUnlocked();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Text(
              AppLocalizations.of(context).pinTitle,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 22,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '*' * _pin.length,
              key: const Key('pin_dots'),
              style: const TextStyle(fontSize: 28, letterSpacing: 8),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const Spacer(),
            for (final row in [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              [
                if (context.read<AuthService>().supportsBiometric) 'bio',
                '0',
                'del',
              ],
            ])
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final k in row)
                    TextButton(
                      key: Key('pin_$k'),
                      onPressed: k == 'del'
                          ? _backspace
                          : k == 'bio'
                          ? _bio
                          : () => _digit(k),
                      child: Text(
                        k == 'del'
                            ? '⌫'
                            : k == 'bio'
                            ? 'BIO'
                            : k,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                ],
              ),
            if (_hasPasskey)
              TextButton(
                key: const Key('unlock_passkey'),
                onPressed: _passkeyBusy ? null : _passkey,
                child: Text(AppLocalizations.of(context).passkeyLabel),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
