import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../utils/date_formatters.dart';
import '../widgets/tag_chip.dart';
import '../widgets/app_motion.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/mood_weather_bar.dart';
import 'photo_viewer_screen.dart';
import 'diary_editor_tab.dart';

/// Read/view screen for a diary entry: full date, title, mood/weather icons,
/// location name, full block contents, and a toolbar (Edit / Delete / Bookmark).
class DiaryViewerScreen extends StatefulWidget {
  const DiaryViewerScreen({super.key, required this.entryId});

  final String entryId;

  @override
  State<DiaryViewerScreen> createState() => _DiaryViewerScreenState();
}

class _DiaryViewerScreenState extends State<DiaryViewerScreen> {
  DiaryEntry? _entry;
  Topic? _topic;
  List<DiaryEntry> _siblings = const [];
  bool _loading = true;
  late String _entryId;

  @override
  void initState() {
    super.initState();
    _entryId = widget.entryId;
    _load();
  }

  Future<void> _load() async {
    final svc = context.read<DatabaseService>();
    final entry = await svc.getDiaryEntry(_entryId);
    var siblings = const <DiaryEntry>[];
    Topic? topic;
    if (entry != null) {
      final all = await svc.getAllDiaryEntries();
      siblings = all.where((e) => e.topicId == entry.topicId).toList()
        ..sort((a, b) {
          final byDate = b.createdAt.compareTo(a.createdAt);
          return byDate != 0 ? byDate : b.id.compareTo(a.id);
        });
      final topics = await svc.getAllTopics();
      topic = topics.where((t) => t.id == entry.topicId).firstOrNull;
    }
    if (mounted) {
      setState(() {
        _entry = entry;
        _topic = topic;
        _siblings = siblings;
        _loading = false;
      });
    }
  }

  int get _index => _siblings.indexWhere((e) => e.id == _entryId);

  Future<void> _toggleBookmark() async {
    final entry = _entry;
    if (entry == null) return;
    final svc = context.read<DatabaseService>();
    await svc.setBookmarked(entry.id, !entry.isBookmarked);
    await _load();
  }

  Future<void> _delete() async {
    final entry = _entry;
    if (entry == null) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteDiaryConfirm),
        content: Text(entry.title.isEmpty ? l10n.untitled : entry.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteLabel),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final svc = context.read<DatabaseService>();
      await svc.deleteDiaryEntry(entry.id);
      if (mounted) Navigator.pop(context, false);
    }
  }

  void _edit() {
    final entry = _entry;
    final topic = _topic;
    if (entry == null || topic == null) return;
    Navigator.of(context)
        .push<bool>(
          LiquidGlassSheetRoute(
            builder: (_) => DiaryEditorTab(topic: topic, entry: entry),
          ),
        )
        .then((saved) {
          if (saved == true && mounted) _load();
        });
  }

  Future<void> _go(int delta) async {
    final i = _index;
    final next = i + delta;
    if (i < 0 || next < 0 || next >= _siblings.length) return;
    setState(() {
      _entryId = _siblings[next].id;
      _loading = true;
    });
    await _load();
  }

  String _moodLabel(AppLocalizations l10n, DiaryEntry entry) {
    if (entry.mood == Mood.custom && entry.customMoodLabel.isNotEmpty) {
      return entry.customMoodLabel;
    }
    return switch (entry.mood) {
      Mood.veryHappy => l10n.moodVeryHappy,
      Mood.happy => l10n.moodHappy,
      Mood.neutral => l10n.moodNeutral,
      Mood.unhappy => l10n.moodUnhappy,
      Mood.veryUnhappy => l10n.moodVeryUnhappy,
      Mood.custom => l10n.moodCustom,
    };
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final theme = context.watch<AppTheme>();
    if (_loading || _entry == null) {
      return ColoredBox(
        color: glass.sheetBackground,
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    final l10n = AppLocalizations.of(context);
    final entry = _entry!;
    final monthYear = DateFormatters.monthYear(context, entry.createdAt);
    final day = DateFormatters.dayNumber(entry.createdAt);
    final weekdayTime = DateFormatters.weekdayAndTime(context, entry.createdAt);
    final index = _index;
    final hasPrev = index > 0;
    final hasNext = index >= 0 && index < _siblings.length - 1;
    final moodLabel = _moodLabel(l10n, entry);
    final weatherLabel = weatherConditionLabel(l10n, entry.weather.condition);
    final reduce = MediaQuery.disableAnimationsOf(context);

    return SheetDismissible(
      child: ColoredBox(
        color: glass.sheetBackground,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    LiquidGlassIconButton(
                      icon: Icons.close,
                      tooltip: l10n.closeLabel,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      key: const Key('entry_menu'),
                      tooltip: l10n.moreLabel,
                      icon: const Icon(Icons.more_horiz),
                      position: PopupMenuPosition.under,
                      color: glass.sheetBackground,
                      surfaceTintColor: Colors.transparent,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          glass.innerBoxRadius,
                        ),
                        side: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? glass.glassBorderTop
                              : Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      onSelected: (v) {
                        if (v == 'edit') _edit();
                        if (v == 'delete') _delete();
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_outlined,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.editLabel,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(height: 1),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                l10n.deleteLabel,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    LiquidGlassIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: l10n.editLabel,
                      onPressed: _edit,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeOut,
                  child: ListView(
                    key: ValueKey(entry.id),
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.diaryContentHorizontalPadding,
                      12,
                      AppTheme.diaryContentHorizontalPadding,
                      96,
                    ),
                    children: [
                      Text(
                        monthYear,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        day,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 44,
                          fontWeight: FontWeight.w300,
                          height: 1.05,
                          color: theme.accent,
                        ),
                      ),
                      Text(
                        weekdayTime,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        entry.title.isEmpty ? l10n.untitled : entry.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          if (entry.location.name.trim().isNotEmpty)
                            _Meta(
                              icon: Icons.place_outlined,
                              label: entry.location.name,
                            ),
                          _Meta(
                            icon: weatherConditionIcon(entry.weather.condition),
                            label: weatherLabel,
                          ),
                          _Meta(
                            icon: Icons.mood_outlined,
                            label: moodLabel,
                            key: entry.mood == Mood.custom
                                ? const Key('custom_mood_label')
                                : null,
                          ),
                        ],
                      ),
                      if (entry.tags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.start,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final tag in entry.tags)
                              TagChip(
                                label: tag.startsWith('#') ? tag : '#$tag',
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      for (final block in entry.blocks) ...[
                        if (block.type == BlockType.text)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              block.content,
                              textAlign: TextAlign.start,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 16,
                                color: Theme.of(context).colorScheme.onSurface,
                                height: 1.55,
                              ),
                            ),
                          ),
                        if (block.type == BlockType.photo)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: kIsWeb
                                ? FutureBuilder<Uint8List?>(
                                    future: StorageService().readImageBytes(
                                      block.content,
                                    ),
                                    builder: (context, snap) {
                                      final bytes = snap.data;
                                      if (bytes == null) {
                                        return const SizedBox(
                                          height: 120,
                                          child: Icon(Icons.image_outlined),
                                        );
                                      }
                                      return GestureDetector(
                                        onTap: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PhotoViewerScreen(
                                              imageBytes: bytes,
                                              heroTag: block.content,
                                            ),
                                          ),
                                        ),
                                        child: Hero(
                                          tag: block.content,
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              glass.innerBoxRadius,
                                            ),
                                            child: Image.memory(
                                              bytes,
                                              height: 220,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : FutureBuilder(
                                    future: StorageService().getImageFile(
                                      block.content,
                                    ),
                                    builder: (context, snap) {
                                      final file = snap.data;
                                      if (file == null || !file.existsSync()) {
                                        return const SizedBox(
                                          height: 120,
                                          child: Center(
                                            child: Icon(Icons.image_outlined),
                                          ),
                                        );
                                      }
                                      return GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => PhotoViewerScreen(
                                                imageFile: file,
                                                heroTag: block.content,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Hero(
                                          tag: block.content,
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              glass.innerBoxRadius,
                                            ),
                                            child: Image.file(
                                              file,
                                              height: 220,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    LiquidGlassPill(
                      enableBlur: false,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: l10n.previousEntry,
                            onPressed: hasPrev ? () => _go(-1) : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            tooltip: l10n.nextEntry,
                            onPressed: hasNext ? () => _go(1) : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    LiquidGlassIconButton(
                      icon: entry.isBookmarked
                          ? Icons.bookmark
                          : Icons.bookmark_outline,
                      tooltip: l10n.bookmarkLabel,
                      onPressed: _toggleBookmark,
                      foreground: entry.isBookmarked ? theme.accent : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label, super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
