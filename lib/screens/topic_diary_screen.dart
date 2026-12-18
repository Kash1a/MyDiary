import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../utils/date_formatters.dart';
import '../widgets/add_topic_dialog.dart';
import '../widgets/appearance_background.dart';
import '../widgets/app_motion.dart';
import '../widgets/diary_card.dart';
import '../widgets/liquid_glass.dart';
import 'calendar_tab.dart';
import 'diary_editor_tab.dart';
import 'diary_viewer_screen.dart';
import 'photo_overview_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

const lastOpenTopicKey = 'last_open_topic_id';

Future<void> rememberOpenTopic(String topicId) async {
  final sp = await SharedPreferences.getInstance();
  await sp.setString(lastOpenTopicKey, topicId);
}

/// Loads the last (or default) diary topic, then shows [TopicDiaryScreen].
class DiaryHomeScreen extends StatefulWidget {
  const DiaryHomeScreen({
    super.key,
    this.openNewEntry = false,
    this.openSearch = false,
  });

  final bool openNewEntry;
  final bool openSearch;

  @override
  State<DiaryHomeScreen> createState() => _DiaryHomeScreenState();
}

class _DiaryHomeScreenState extends State<DiaryHomeScreen> {
  Topic? _topic;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final db = context.read<DatabaseService>();
      final topics = (await db.getAllTopics())
          .where((t) => t.type == TopicType.diary)
          .toList();
      if (!mounted) return;
      if (topics.isEmpty) {
        setState(() => _loadFailed = true);
        return;
      }
      final sp = await SharedPreferences.getInstance();
      final lastId = sp.getString(lastOpenTopicKey);
      final match = topics.where((t) => t.id == lastId);
      final chosen = match.isNotEmpty ? match.first : topics.first;
      await rememberOpenTopic(chosen.id);
      if (!mounted) return;
      setState(() => _topic = chosen);
    } catch (error, stackTrace) {
      debugPrint('$error\n$stackTrace');
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topic = _topic;
    if (topic == null) {
      return Scaffold(
        body: Center(
          child: _loadFailed
              ? Text(AppLocalizations.of(context).diaryTopicLoadError)
              : const CircularProgressIndicator(),
        ),
      );
    }
    return TopicDiaryScreen(
      topic: topic,
      openEditor: widget.openNewEntry,
      openSearch: widget.openSearch,
    );
  }
}

/// Single-space diary timeline (no Entries/Calendar/Diary tabs).
class TopicDiaryScreen extends StatefulWidget {
  const TopicDiaryScreen({
    super.key,
    required this.topic,
    this.initialTab = 0,
    this.openEditor = false,
    this.openSearch = false,
  });

  final Topic topic;
  final int initialTab;
  final bool openEditor;
  final bool openSearch;

  @override
  State<TopicDiaryScreen> createState() => _TopicDiaryScreenState();
}

class _TopicDiaryScreenState extends State<TopicDiaryScreen> {
  late Topic _topic;
  DateTime? _dayFilter;
  Stream<List<DiaryEntry>>? _entries;
  bool _openedEditor = false;
  bool _showBookmarked = false;

  @override
  void initState() {
    super.initState();
    _topic = widget.topic;
    if (widget.openSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openSearch();
      });
    } else if (widget.openEditor || widget.initialTab == 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_openedEditor) return;
        _openedEditor = true;
        _openEditor();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _entries ??= context.read<DatabaseService>().watchDiaryEntries(_topic.id);
  }

  void _bindEntries() {
    _entries = context.read<DatabaseService>().watchDiaryEntries(_topic.id);
  }

  Future<void> _openEditor() async {
    if (!mounted) return;
    await showModalBottomSheet<Object?>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      builder: (_) => DiaryEditorTab(topic: _topic),
    );
    if (!mounted) return;
    _bindEntries();
    setState(() {});
  }

  Future<void> _openSearch() async {
    await Navigator.push(
      context,
      LiquidGlassSheetRoute<void>(builder: (_) => const SearchScreen()),
    );
  }

  Future<void> _openCalendar(DateTime month) async {
    await Navigator.push<void>(
      context,
      LiquidGlassSheetRoute<void>(
        builder: (ctx) => SheetDismissible(
          child: ColoredBox(
            color: LiquidGlassTheme.of(ctx).sheetBackground,
            child: SafeArea(
              child: CalendarTab(
                topic: _topic,
                initialMonth: month,
                initialSelectedDay: _dayFilter,
                onDayChosen: (day) {
                  Navigator.pop(ctx);
                  setState(() => _dayFilter = day);
                },
                onClearFilter: () {
                  Navigator.pop(ctx);
                  setState(() => _dayFilter = null);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openTopicSheet() async {
    await Navigator.push<void>(
      context,
      LiquidGlassSheetRoute<void>(
        builder: (ctx) => _TopicMenuSheet(
          current: _topic,
          onChanged: (topic) {
            if (topic.id == _topic.id) setState(() => _topic = topic);
          },
          onDeleted: (id, fallback) {
            if (id == _topic.id) {
              Navigator.pop(ctx);
              _onTopicPicked(fallback);
            }
          },
          bookmarkedSelected: _showBookmarked,
          onSelect: (topic) {
            Navigator.pop(ctx);
            _onTopicPicked(topic);
          },
          onSelectBookmarked: () {
            Navigator.pop(ctx);
            _onBookmarksPicked();
          },
        ),
      ),
    );
  }

  void _onTopicPicked(Topic topic) {
    if (topic.type != TopicType.diary) return;
    rememberOpenTopic(topic.id);
    setState(() {
      _topic = topic;
      _showBookmarked = false;
      _dayFilter = null;
      _bindEntries();
    });
  }

  void _onBookmarksPicked() {
    setState(() {
      _showBookmarked = true;
      _dayFilter = null;
      _entries = context.read<DatabaseService>().watchDiaryEntries(
        bookmarkedFilterId,
      );
    });
  }

  List<_MonthGroup> _groups(List<DiaryEntry> entries) {
    final filtered = _dayFilter == null
        ? entries
        : entries
              .where(
                (e) =>
                    e.createdAt.year == _dayFilter!.year &&
                    e.createdAt.month == _dayFilter!.month &&
                    e.createdAt.day == _dayFilter!.day,
              )
              .toList();
    final map = <String, _MonthGroup>{};
    for (final e in filtered) {
      final key = '${e.createdAt.year}-${e.createdAt.month}';
      final group = map.putIfAbsent(
        key,
        () => _MonthGroup(year: e.createdAt.year, month: e.createdAt.month),
      );
      group.entries.add(e);
    }
    return map.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = LiquidGlassTheme.of(context);
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    return SheetBackdropScale(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: glass.canvasGradient),
        child: AppearanceBackground(
          useDarkThemeBackground: true,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              elevation: 0,
              leading: routeCurrent
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: LiquidGlassIconButton(
                        icon: Icons.menu,
                        tooltip: l10n.topicsMenu,
                        onPressed: _openTopicSheet,
                      ),
                    )
                  : const SizedBox.shrink(),
              title: GestureDetector(
                onTap: _openTopicSheet,
                child: Column(
                  children: [
                    Text(
                      l10n.brandedTitleSpaced,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 4.2,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    if (_showBookmarked)
                      Text(
                        l10n.savedLabel,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      )
                    else if (_topic.title.trim().toLowerCase() != 'my diary')
                      Text(
                        _topic.title,
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              centerTitle: true,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: LiquidGlassIconButton(
                    key: const Key('open_search'),
                    icon: Icons.search,
                    tooltip: l10n.searchLabel,
                    onPressed: _openSearch,
                  ),
                ),
              ],
            ),
            floatingActionButton:
                (ModalRoute.of(context)?.isCurrent ?? true)
                ? _WriteFab(onPressed: _openEditor)
                : null,
            body: Column(
              children: [
                if (_dayFilter != null)
                  _DayFilterBar(
                    day: _dayFilter!,
                    onOpenCalendar: () => _openCalendar(_dayFilter!),
                    onClear: () => setState(() => _dayFilter = null),
                  ),
                Expanded(
                  child: StreamBuilder<List<DiaryEntry>>(
                    stream: _entries,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        debugPrint('${snapshot.error}\n${snapshot.stackTrace}');
                        return Center(child: Text(l10n.diaryLoadError));
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final entries = snapshot.data!;
                      if (entries.isEmpty) {
                        final now = DateTime.now();
                        return Column(
                          children: [
                            _MonthHeader(
                              month: now.month,
                              year: now.year,
                              onTap: () => _openCalendar(now),
                            ),
                            Expanded(
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _showBookmarked
                                          ? Icons.bookmark_outline
                                          : Icons.book_outlined,
                                      size: 56,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _showBookmarked
                                          ? l10n.noBookmarksYet
                                          : l10n.noDiaryYet,
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      final groups = _groups(entries);
                      if (groups.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.noDiaryOnDay,
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                ),
                              ),
                              if (_dayFilter != null) ...[
                                const SizedBox(height: 12),
                                TextButton(
                                  key: const Key('pick_another_day'),
                                  onPressed: () => _openCalendar(_dayFilter!),
                                  child: Text(l10n.pickAnotherDay),
                                ),
                                TextButton(
                                  key: const Key('view_full_timeline'),
                                  onPressed: () =>
                                      setState(() => _dayFilter = null),
                                  child: Text(l10n.clearDayFilter),
                                ),
                              ],
                            ],
                          ),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88, top: 8),
                        itemCount: groups.length,
                        itemBuilder: (context, i) {
                          final g = groups[i];
                          return Column(
                            children: [
                              _MonthHeader(
                                month: g.month,
                                year: g.year,
                                onTap: () =>
                                    _openCalendar(DateTime(g.year, g.month)),
                              ),
                              for (final e in g.entries)
                                DiaryCard(
                                  entry: e,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      LiquidGlassSheetRoute<void>(
                                        builder: (_) =>
                                            DiaryViewerScreen(entryId: e.id),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayFilterBar extends StatelessWidget {
  const _DayFilterBar({
    required this.day,
    required this.onOpenCalendar,
    required this.onClear,
  });

  final DateTime day;
  final VoidCallback onOpenCalendar;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = DateFormatters.fullDate(context, day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: SizedBox(
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: InkWell(
                  key: const Key('day_filter_chip'),
                  onTap: onOpenCalendar,
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                key: const Key('clear_day_filter'),
                tooltip: l10n.clearDayFilter,
                icon: const Icon(Icons.close, size: 18),
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                onPressed: onClear,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthGroup {
  _MonthGroup({required this.year, required this.month});
  final int year;
  final int month;
  final List<DiaryEntry> entries = [];
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.year,
    required this.onTap,
  });

  final int month;
  final int year;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final formattedMonth = DateFormat.MMMM(locale.toString())
        .format(DateTime(year, month));
    final monthName = locale.languageCode == 'vi'
        ? '${formattedMonth[0].toUpperCase()}${formattedMonth.substring(1)}'
        : formattedMonth;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      monthName,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 30,
                        fontWeight: FontWeight.w300,
                        height: 1.0,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.calendar_today_outlined,
                  size: 22,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '$year',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WriteFab extends StatelessWidget {
  const _WriteFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final glass = LiquidGlassTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Tooltip(
      message: l10n.newDiary,
      child: Material(
        color: theme.accent.withValues(alpha: 0.88),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Ink(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: glass.glassBorderTop, width: 1),
              boxShadow: glass.glassShadow,
            ),
            child: const Icon(Icons.edit_outlined, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _TopicMenuSheet extends StatefulWidget {
  const _TopicMenuSheet({
    required this.current,
    required this.onSelect,
    required this.onChanged,
    required this.onDeleted,
    required this.onSelectBookmarked,
    this.bookmarkedSelected = false,
  });

  final Topic current;
  final ValueChanged<Topic> onSelect;
  final ValueChanged<Topic> onChanged;
  final void Function(String, Topic) onDeleted;
  final VoidCallback onSelectBookmarked;
  final bool bookmarkedSelected;

  @override
  State<_TopicMenuSheet> createState() => _TopicMenuSheetState();
}

class _TopicMenuSheetState extends State<_TopicMenuSheet> {
  Stream<List<Topic>>? _topics;
  DatabaseService? _db;
  int _savedCount = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = context.read<DatabaseService>();
    if (_topics == null) {
      _topics = db.watchTopics();
      _db = db;
      db.addListener(_loadSavedCount);
      _loadSavedCount();
    }
  }

  @override
  void dispose() {
    _db?.removeListener(_loadSavedCount);
    super.dispose();
  }

  Future<void> _loadSavedCount() async {
    final db = _db;
    if (db == null) return;
    final entries = await db.getAllDiaryEntries();
    if (!mounted) return;
    setState(() {
      _savedCount = entries.where((e) => e.isBookmarked).length;
    });
  }

  Future<void> _manageTopic(Topic topic, List<Topic> topics) async {
    final l10n = AppLocalizations.of(context);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(topic.title),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'edit'),
            child: Text(l10n.renameLabel),
          ),
          SimpleDialogOption(
            onPressed: topics.length > 1
                ? () => Navigator.pop(ctx, 'delete')
                : null,
            child: Text(l10n.deleteLabel),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      var value = topic.title;
      final title = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.renameLabel),
          content: TextFormField(
            initialValue: topic.title,
            onChanged: (text) => value = text,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.nameLabel),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = value.trim();
                if (trimmed.isNotEmpty) Navigator.pop(ctx, trimmed);
              },
              child: Text(l10n.saveLabel),
            ),
          ],
        ),
      );
      if (!mounted || title == null) return;
      final updated = topic.copyWith(title: title);
      await context.read<DatabaseService>().upsertTopic(updated);
      if (mounted) widget.onChanged(updated);
    } else if (action == 'delete') {
      final db = context.read<DatabaseService>();
      final entries = await db.watchDiaryEntries(topic.id).first;
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${l10n.deleteLabel}: ${topic.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              Text(l10n.deleteNotebookConfirm),
              Text(l10n.widgetEntryCount(entries.length)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.deleteLabel),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final remaining = (await db.getAllTopics())
          .where((t) => t.type == TopicType.diary && t.id != topic.id)
          .toList();
      if (!mounted || remaining.isEmpty) return;
      await db.deleteDiaryTopic(topic.id);
      if (mounted) widget.onDeleted(topic.id, remaining.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = LiquidGlassTheme.of(context);
    return SheetDismissible(
      child: Material(
        color: glass.sheetBackground,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  l10n.topicsMenu,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Topic>>(
                  stream: _topics,
                  builder: (context, snapshot) {
                    final topics = (snapshot.data ?? const <Topic>[])
                        .where((t) => t.type == TopicType.diary)
                        .toList();
                    return ListView(
                      children: [
                        ListTile(
                          key: const Key('saved_bookmarks_menu_item'),
                          selected: widget.bookmarkedSelected,
                          leading: const Icon(Icons.bookmark),
                          title: Text(l10n.savedLabel),
                          trailing: Text('$_savedCount'),
                          onTap: widget.onSelectBookmarked,
                        ),
                        for (final t in topics)
                          ListTile(
                            selected:
                                !widget.bookmarkedSelected &&
                                t.id == widget.current.id,
                            title: Text(t.title),
                            onTap: () => widget.onSelect(t),
                            onLongPress: () => _manageTopic(t, topics),
                          ),
                        ListTile(
                          key: const Key('add_topic_menu_item'),
                          leading: const Icon(Icons.add),
                          title: Text(l10n.addTopic),
                          onTap: () {
                            showDialog<void>(
                              context: context,
                              builder: (_) => const AddTopicDialog(),
                            );
                          },
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.settings_outlined),
                          title: Text(l10n.settings),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              AppPageRoute(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                        ListTile(
                          key: const Key('photo_overview'),
                          leading: const Icon(Icons.photo_library_outlined),
                          title: Text(l10n.photoOverview),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              AppPageRoute(
                                builder: (_) =>
                                    PhotoOverviewScreen(topic: widget.current),
                              ),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
