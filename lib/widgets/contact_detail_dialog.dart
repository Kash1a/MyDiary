import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../models/contact_item.dart';
import '../theme/app_theme.dart';

class ContactDetailDialog extends StatelessWidget {
  const ContactDetailDialog({
    super.key,
    required this.item,
    this.onEdit,
    this.onDelete,
    this.launchUri,
  });

  final ContactItem item;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final Future<bool> Function(Uri uri)? launchUri;

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: item.phone);
    final launcher = launchUri ?? launchUrl;
    await launcher(uri);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        item.name,
        style: const TextStyle(fontFamily: AppTheme.fontFamily),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.phone.isNotEmpty)
            InkWell(
              key: const Key('contact_phone_tap'),
              onTap: _call,
              child: Text(item.phone),
            ),
          if (item.relation != null) Text(item.relation!),
          if (item.note != null) Text(item.note!),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('contact_call'),
          onPressed: _call,
          child: Text(AppLocalizations.of(context).callLabel),
        ),
        TextButton(
          onPressed: onEdit,
          child: Text(AppLocalizations.of(context).editLabel),
        ),
        TextButton(
          onPressed: onDelete,
          child: Text(AppLocalizations.of(context).deleteLabel),
        ),
      ],
    );
  }
}
