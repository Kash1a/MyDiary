import 'package:material_ui/material_ui.dart';

import '../models/memo_item.dart';
import '../theme/app_theme.dart';

class MemoItemTile extends StatelessWidget {
  const MemoItemTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onTap,
  });

  final MemoItem item;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Checkbox(value: item.isDone, onChanged: (_) => onToggle()),
      title: Text(
        item.content,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          decoration: item.isDone ? TextDecoration.lineThrough : null,
          color: item.isDone ? AppTheme.textSecondary : AppTheme.textPrimary,
        ),
      ),
      trailing: const Icon(Icons.drag_handle),
      onTap: onTap,
    );
  }
}
