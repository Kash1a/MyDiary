import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../l10n/app_localizations.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';

class AddTopicDialog extends StatefulWidget {
  const AddTopicDialog({super.key});

  @override
  State<AddTopicDialog> createState() => _AddTopicDialogState();
}

class _AddTopicDialogState extends State<AddTopicDialog> {
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    final db = context.read<DatabaseService>();
    final color = context.read<AppTheme>().accent;
    final existing = await db.getAllTopics();
    await db.upsertTopic(
      Topic(
        id: const Uuid().v4(),
        title: title,
        subtitle: '',
        color:
            '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}',
        type: TopicType.diary,
        sortOrder: existing.length,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('add_topic_dialog'),
      title: Text(l10n.addTopic),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('add_topic_title'),
            controller: _title,
            autofocus: true,
            style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
            decoration: InputDecoration(labelText: l10n.nameLabel),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: const Key('add_topic_save'),
          onPressed: _save,
          child: Text(l10n.saveLabel),
        ),
      ],
    );
  }
}
