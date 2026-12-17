import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/contact_item.dart';
import '../models/topic.dart';
import '../services/contacts_import_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/contact_detail_dialog.dart';
import '../widgets/contact_editor_dialog.dart';
import '../widgets/contact_item_tile.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key, required this.topic});

  final Topic topic;

  Future<void> _import(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(ctx).importContactsConfirm),
        content: Text(AppLocalizations.of(ctx).importingContacts),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(ctx).cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(ctx).allowLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(AppLocalizations.of(ctx).importingContacts)),
          ],
        ),
      ),
    );
    final db = context.read<DatabaseService>();
    final result = await ContactsImportService(db: db)
        .importFromPhone(topic.id);
    if (!context.mounted) return;
    Navigator.pop(context);
    final msg = result.denied
        ? 'Không có quyền đọc danh bạ'
        : 'Nhập ${result.imported}, bỏ qua ${result.skipped}, lỗi ${result.failed}';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _edit(BuildContext context, [ContactItem? item]) async {
    final result = await showDialog<ContactItem>(
      context: context,
      builder: (_) => ContactEditorDialog(topicId: topic.id, initial: item),
    );
    if (result == null || !context.mounted) return;
    final db = context.read<DatabaseService>();
    if (item == null) {
      await db.insertContact(result);
    } else {
      await db.updateContact(result);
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
        actions: [
          IconButton(
            key: const Key('import_contacts'),
            tooltip: 'Import',
            icon: const Icon(Icons.import_contacts),
            onPressed: () => _import(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_contact'),
        onPressed: () => _edit(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<ContactItem>>(
        stream: db.watchContacts(topic.id),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'Chưa có danh bạ',
                style: TextStyle(fontFamily: AppTheme.fontFamily),
              ),
            );
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              return ContactItemTile(
                item: item,
                onTap: () async {
                  await showDialog<void>(
                    context: context,
                    builder: (_) => ContactDetailDialog(
                      item: item,
                      onEdit: () {
                        Navigator.pop(context);
                        _edit(context, item);
                      },
                      onDelete: () async {
                        Navigator.pop(context);
                        await db.deleteContact(item.id);
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
