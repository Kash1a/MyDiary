import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/memo_item.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/memo_editor_dialog.dart';
import '../widgets/memo_item_tile.dart';

class MemoScreen extends StatelessWidget {
  const MemoScreen({super.key, required this.topic});

  final Topic topic;

  Future<void> _edit(BuildContext context, [MemoItem? item]) async {
    final content = await showDialog<String>(
      context: context,
      builder: (_) => MemoEditorDialog(initial: item?.content ?? ''),
    );
    if (content == null || !context.mounted) return;
    final db = context.read<DatabaseService>();
    if (item == null) {
      await db.insertMemo(
        MemoItem(
          id: '',
          topicId: topic.id,
          content: content,
          isDone: false,
          sortOrder: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } else {
      await db.updateMemo(item.copyWith(content: content));
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          topic.title,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_memo'),
        onPressed: () => _edit(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<MemoItem>>(
        stream: db.watchMemos(topic.id),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'Chưa có ghi chú',
                style: TextStyle(fontFamily: AppTheme.fontFamily),
              ),
            );
          }
          return ReorderableListView.builder(
            itemCount: items.length,
            onReorderItem: (oldIndex, newIndex) async {
              final next = List<MemoItem>.from(items);
              final moved = next.removeAt(oldIndex);
              next.insert(newIndex, moved);
              await db.reorderMemos(next);
            },
            itemBuilder: (context, i) {
              final item = items[i];
              return MemoItemTile(
                key: ValueKey(item.id),
                item: item,
                onToggle: () =>
                    db.updateMemo(item.copyWith(isDone: !item.isDone)),
                onTap: () => _edit(context, item),
              );
            },
          );
        },
      ),
    );
  }
}
