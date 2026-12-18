import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class PasskeySettingsTile extends StatefulWidget {
  const PasskeySettingsTile({super.key, required this.auth});
  final AuthService auth;

  @override
  State<PasskeySettingsTile> createState() => _PasskeySettingsTileState();
}

class _PasskeySettingsTileState extends State<PasskeySettingsTile> {
  bool _registered = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.auth.hasPasskey().then((value) {
      if (mounted) setState(() => _registered = value);
    });
  }

  Future<void> _register() async {
    var enteredPin = '';
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context).passkeyRegister),
        content: TextField(
          key: const Key('passkey_pin'),
          onChanged: (value) => enteredPin = value,
          obscureText: true,
          keyboardType: TextInputType.number,
          style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
          decoration: const InputDecoration(labelText: 'Xác nhận PIN hiện tại'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).cancelLabel),
          ),
          TextButton(
            key: const Key('confirm_passkey'),
            onPressed: () => Navigator.pop(ctx, enteredPin),
            child: Text(AppLocalizations.of(context).registerLabel),
          ),
        ],
      ),
    );
    // Wait for the dialog route to finish disposing its text field.
    if (pin == null || !mounted) return;
    setState(() => _busy = true);
    final ok = await widget.auth.registerPasskey(pin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _registered = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Đã đăng ký Passkey'
              : 'Không thể đăng ký. Kiểm tra PIN hoặc thử lại.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        key: const Key('register_passkey'),
        leading: const Icon(Icons.key),
        title: Text(_registered ? 'Thay Passkey' : 'Đăng ký Passkey'),
        subtitle: const Text(
          'Khóa giao diện trên trình duyệt này; PIN luôn khả dụng. Không mã hóa nhật ký.',
        ),
        onTap: _busy ? null : _register,
      ),
      if (_registered)
        ListTile(
          title: Text(AppLocalizations.of(context).passkeyRemove),
          onTap: _busy
              ? null
              : () async {
                  await widget.auth.removePasskey();
                  if (mounted) setState(() => _registered = false);
                },
        ),
    ],
  );
}
