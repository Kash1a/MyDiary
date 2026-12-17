import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class MemoEditorDialog extends StatefulWidget {
  const MemoEditorDialog({super.key, this.initial = ''});

  final String initial;

  @override
  State<MemoEditorDialog> createState() => _MemoEditorDialogState();
}

class _MemoEditorDialogState extends State<MemoEditorDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        AppLocalizations.of(context).topicMemo,
        style: const TextStyle(fontFamily: AppTheme.fontFamily),
      ),
      content: TextField(
        key: const Key('memo_content_field'),
        controller: _ctrl,
        autofocus: true,
        maxLines: 4,
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context).bodyHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context).cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(AppLocalizations.of(context).saveLabel),
        ),
      ],
    );
  }
}
