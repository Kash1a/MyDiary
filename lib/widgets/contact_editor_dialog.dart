import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/contact_item.dart';
import '../theme/app_theme.dart';

class ContactEditorDialog extends StatefulWidget {
  const ContactEditorDialog({super.key, required this.topicId, this.initial});

  final String topicId;
  final ContactItem? initial;

  @override
  State<ContactEditorDialog> createState() => _ContactEditorDialogState();
}

class _ContactEditorDialogState extends State<ContactEditorDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _relation;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _name = TextEditingController(text: i?.name ?? '');
    _phone = TextEditingController(text: i?.phone ?? '');
    _relation = TextEditingController(text: i?.relation ?? '');
    _note = TextEditingController(text: i?.note ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _relation.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.pop(
      context,
      ContactItem(
        id: widget.initial?.id ?? '',
        topicId: widget.topicId,
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        photo: widget.initial?.photo,
        relation: _relation.text.trim().isEmpty ? null : _relation.text.trim(),
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Danh bạ',
        style: TextStyle(fontFamily: AppTheme.fontFamily),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('contact_name_field'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Tên'),
            ),
            TextField(
              key: const Key('contact_phone_field'),
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Điện thoại'),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              key: const Key('contact_relation_field'),
              controller: _relation,
              decoration: const InputDecoration(labelText: 'Quan hệ'),
            ),
            TextField(
              key: const Key('contact_note_field'),
              controller: _note,
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context).cancelLabel),
        ),
        TextButton(
          onPressed: _save,
          child: Text(AppLocalizations.of(context).saveLabel),
        ),
      ],
    );
  }
}
