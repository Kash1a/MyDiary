import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/diary_card.dart';
import '../widgets/app_motion.dart';
import '../screens/diary_viewer_screen.dart';

/// Entries tab: stream of DiaryCards, newest first, empty state + FAB.
class DiaryEntriesTab extends StatefulWidget {
  const DiaryEntriesTab({super.key, required this.topic});

  final Topic topic;

  @override
  State<DiaryEntriesTab> createState() => _DiaryEntriesTabState();
}

class _DiaryEntriesTabState extends State<DiaryEntriesTab> {
  Stream<List<DiaryEntry>>? _entries;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _entries ??= context.read<DatabaseService>().watchDiaryEntries(
      widget.topic.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DiaryEntry>>(
      stream: _entries,
      builder: (context, snapshot) {
        final entries = snapshot.data ?? const [];
        Widget content() {
          if (!snapshot.hasData) {
            return const Center(child: SizedBox.shrink());
          }
          if (entries.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.book_outlined,
                    size: 56,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppLocalizations.of(context).noDiaryYet,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      color: AppTheme.textSecondary,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: entries.length,
            itemBuilder: (context, i) => DiaryCard(
              entry: entries[i],
              onTap: () {
                Navigator.push(
                  context,
                  AppSheetRoute(
                    builder: (context) =>
                        DiaryViewerScreen(entryId: entries[i].id),
                  ),
                );
              },
            ),
          );
        }

        return AnimatedSwitcher(
          duration: motionDuration(context),
          transitionBuilder: motionSwitcherTransition,
          child: KeyedSubtree(
            key: ValueKey(
              !snapshot.hasData
                  ? 'loading'
                  : entries.isEmpty
                  ? 'empty'
                  : 'entries',
            ),
            child: content(),
          ),
        );
      },
    );
  }
}
