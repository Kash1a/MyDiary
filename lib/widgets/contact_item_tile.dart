import 'package:material_ui/material_ui.dart';

import '../models/contact_item.dart';
import '../theme/app_theme.dart';

class ContactItemTile extends StatelessWidget {
  const ContactItemTile({super.key, required this.item, this.onTap});

  final ContactItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppTheme.takiSkyAccent,
        child: Text(
          item.name.isEmpty ? '?' : item.name[0].toUpperCase(),
          style: const TextStyle(color: Colors.white),
        ),
      ),
      title: Text(
        item.name,
        style: const TextStyle(fontFamily: AppTheme.fontFamily),
      ),
      subtitle: Text(
        item.phone,
        style: const TextStyle(fontFamily: AppTheme.fontFamily),
      ),
      onTap: onTap,
    );
  }
}
