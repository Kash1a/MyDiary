import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class SetPinScreen extends StatefulWidget {
  const SetPinScreen({super.key});

  @override
  State<SetPinScreen> createState() => _SetPinScreenState();
}

class _SetPinScreenState extends State<SetPinScreen> {
  final _pin = TextEditingController();
  String? _error;

  Future<void> _save() async {
    final auth = context.read<AuthService>();
    final ok = await auth.setPin(_pin.text.trim());
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _error = 'PIN 4–6 chữ số');
    }
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context).pinTitle,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              key: const Key('set_pin_field'),
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              decoration: InputDecoration(labelText: 'PIN', errorText: _error),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _save,
              child: Text(AppLocalizations.of(context).saveLabel),
            ),
          ],
        ),
      ),
    );
  }
}
