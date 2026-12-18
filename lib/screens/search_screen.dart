import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../services/database_service.dart';
import '../services/search_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/app_motion.dart';
import 'diary_viewer_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _recentKey = 'search_recent_queries';
  final _ctrl = TextEditingController();
  Timer? _debounce;
  int _searchGeneration = 0;
  SearchResult _result = const SearchResult();
  List<String> _recent = [];
  bool _searched = false;
  final Set<String> _selectedTags = {};
  bool _bookmarkedOnly = false;
  bool _matchAll = true;
  List<String> _allTags = [];
  List<DiaryEntry> _allDiaries = [];
  DatabaseService? _db;
  int _tagsGeneration = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final db = context.read<DatabaseService>();
    if (_db != db) {
      _db?.removeListener(_loadTags);
      _db = db;
      db.addListener(_loadTags);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadRecent();
      _loadTags();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _db?.removeListener(_loadTags);
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    final generation = ++_tagsGeneration;
    final searchGeneration = ++_searchGeneration;
    _debounce?.cancel();
    final db = context.read<DatabaseService>();
    final diaries = await db.getAllDiaryEntries();
    final query = _ctrl.text.trim();
    final tags = <String>{};
    for (final e in diaries) {
      tags.addAll(e.tags);
    }
    if (!mounted || generation != _tagsGeneration) return;
    setState(() {
      _allDiaries = diaries;
      _allTags = tags.toList()..sort();
      _selectedTags.removeWhere((tag) => !tags.contains(tag));
      if (searchGeneration == _searchGeneration && query == _ctrl.text.trim()) {
        _result = SearchService.searchEntries(diaries, query);
        _searched = query.isNotEmpty;
      }
    });
  }

  Future<void> _loadRecent() async {
    final db = _db ?? (mounted ? context.read<DatabaseService>() : null);
    if (db != null && db.usesWebStore) {
      final history = await db.getSearchHistory();
      if (!mounted) return;
      setState(() => _recent = history);
      return;
    }
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_recentKey);
    if (!mounted) return;
    setState(() {
      _recent = raw == null ? [] : (jsonDecode(raw) as List).cast<String>();
    });
  }

  Future<void> _persistRecent() async {
    final db = _db;
    if (db != null && db.usesWebStore) {
      await db.saveSearchHistory(_recent);
      return;
    }
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_recentKey, jsonEncode(_recent));
  }

  Future<void> _saveRecent(String q) async {
    final next = [q, ..._recent.where((e) => e != q)].take(8).toList();
    _recent = next;
    await _persistRecent();
  }

  Future<void> _removeRecent(String? query) async {
    setState(() {
      if (query == null) {
        _recent.clear();
      } else {
        _recent.remove(query);
      }
    });
    await _persistRecent();
  }

  Future<void> _showActions(
    Offset position,
    String value, {
    required bool tag,
  }) async {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & Size.zero,
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.photoRadius),
      ),
      items: [
        if (tag) PopupMenuItem(value: 'rename', child: Text(l10n.renameLabel)),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline, color: colors.error),
              const SizedBox(width: 8),
              Text(l10n.deleteLabel),
            ],
          ),
        ),
      ],
    );
    if (!mounted || action == null) return;
    if (!tag) {
      await _removeRecent(value);
      return;
    }
    final db = context.read<DatabaseService>();
    if (action == 'rename') {
      final controller = TextEditingController(text: value);
      final name = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.renameTagTitle),
          content: TextField(controller: controller, autofocus: true),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancelLabel),
            ),
            TextButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) Navigator.pop(dialogContext, name);
              },
              child: Text(l10n.saveLabel),
            ),
          ],
        ),
      );
      if (name != null) {
        if (_selectedTags.remove(value)) {
          setState(() => _selectedTags.add(name));
        }
        await db.renameTag(value, name);
      }
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.deleteTagConfirm),
          content: Text(value),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancelLabel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.deleteLabel),
            ),
          ],
        ),
      );
      if (confirmed == true) await db.deleteTag(value);
    }
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final generation = ++_searchGeneration;
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _run(value, generation),
    );
  }

  Future<void> _run(String value, int generation) async {
    final q = value.trim();
    if (q.isEmpty) {
      setState(() {
        _result = const SearchResult();
        _searched = false;
      });
      return;
    }
    final db = context.read<DatabaseService>();
    final result = await SearchService(db).search(q);
    if (!mounted || generation != _searchGeneration) return;
    await _saveRecent(q);
    if (!mounted || generation != _searchGeneration) return;
    setState(() {
      _result = result;
      _searched = true;
    });
  }

  List<DiaryEntry> get _visibleDiaries {
    final base = _searched ? _result.diaries : _allDiaries;
    final tagged = SearchService.filterByTags(
      base,
      _selectedTags.toList(),
      matchAll: _matchAll,
    );
    if (!_bookmarkedOnly) return tagged;
    return tagged.where((e) => e.isBookmarked).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LiquidGlassTheme.of(context).canvasGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leadingWidth: 72,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: LiquidGlassIconButton(
              icon: Icons.arrow_back,
              tooltip: AppLocalizations.of(context).closeLabel,
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          title: Text(
            AppLocalizations.of(context).searchLabel,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: TextField(
                key: const Key('search_field'),
                controller: _ctrl,
                onChanged: _onChanged,
                style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          AppLocalizations.of(context).tagsLabel,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('bookmark_filter_chip'),
                          avatar: Icon(
                            Icons.bookmark,
                            size: 16,
                            color: _bookmarkedOnly
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                          label: Text(AppLocalizations.of(context).savedLabel),
                          selected: _bookmarkedOnly,
                          backgroundColor: colors.surfaceContainerHigh,
                          selectedColor: colors.primaryContainer,
                          labelStyle: TextStyle(
                            color: _bookmarkedOnly
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                          side: BorderSide(
                            color: _bookmarkedOnly
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                          visualDensity: VisualDensity.compact,
                          onSelected: (selected) {
                            setState(() => _bookmarkedOnly = selected);
                          },
                        ),
                        const Spacer(),
                        if (_selectedTags.length >= 2)
                          Tooltip(
                            message: _matchAll
                                ? AppLocalizations.of(context).tagMatchAny
                                : AppLocalizations.of(context).tagMatchAll,
                            child: TextButton(
                              key: const Key('tag_match_mode'),
                              onPressed: () =>
                                  setState(() => _matchAll = !_matchAll),
                              style: TextButton.styleFrom(
                                foregroundColor: colors.onSurface,
                                backgroundColor: colors.surfaceContainerHigh,
                                visualDensity: VisualDensity.compact,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                              ),
                              child: Text(
                                _matchAll
                                    ? AppLocalizations.of(context).tagMatchAll
                                    : AppLocalizations.of(context).tagMatchAny,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final tag in _allTags)
                          KeyedSubtree(
                            key: Key('tag_filter_$tag'),
                            child: GestureDetector(
                              onLongPressStart: (details) => _showActions(
                                details.globalPosition,
                                tag,
                                tag: true,
                              ),
                              child: FilterChip(
                                label: Text(tag),
                                selected: _selectedTags.contains(tag),
                                backgroundColor: colors.surfaceContainerHigh,
                                selectedColor: colors.primaryContainer,
                                labelStyle: TextStyle(
                                  color: _selectedTags.contains(tag)
                                      ? colors.onPrimaryContainer
                                      : colors.onSurface,
                                ),
                                side: BorderSide(
                                  color: _selectedTags.contains(tag)
                                      ? colors.primary
                                      : colors.outlineVariant,
                                ),
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedTags.add(tag);
                                    } else {
                                      _selectedTags.remove(tag);
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: motionDuration(context),
                transitionBuilder: motionSwitcherTransition,
                child: KeyedSubtree(
                  key: ValueKey(
                    !_searched &&
                            _selectedTags.isEmpty &&
                            !_bookmarkedOnly
                        ? 'recent'
                        : _visibleDiaries.isEmpty
                        ? 'empty'
                        : 'results',
                  ),
                  child: _body(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final diaries = _visibleDiaries;
    final filtering = _selectedTags.isNotEmpty || _bookmarkedOnly;
    if (!_searched && !filtering) {
      if (_recent.isEmpty) {
        return Center(
          child: Text(
            AppLocalizations.of(context).searchPrompt,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        );
      }
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Text(
                  AppLocalizations.of(context).recentSearch,
                  style: const TextStyle(fontFamily: AppTheme.fontFamily),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _removeRecent(null),
                  child: Text(AppLocalizations.of(context).clearAllLabel),
                ),
              ],
            ),
          ),
          for (final q in _recent)
            GestureDetector(
              onLongPressStart: (details) =>
                  _showActions(details.globalPosition, q, tag: false),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                title: Text(q),
                leading: const Icon(Icons.history),
                onTap: () {
                  _ctrl.text = q;
                  _debounce?.cancel();
                  _run(q, ++_searchGeneration);
                },
              ),
            ),
        ],
      );
    }
    if (diaries.isEmpty) {
      return Center(
        child: Text(
          AppLocalizations.of(context).noResults,
          style: const TextStyle(fontFamily: AppTheme.fontFamily),
        ),
      );
    }
    return ListView(
      children: [
        if (diaries.isNotEmpty) ...[
          ListTile(title: Text(AppLocalizations.of(context).diarySection)),
          for (final e in diaries)
            ListTile(
              title: Text(
                e.title.isEmpty
                    ? AppLocalizations.of(context).untitled
                    : e.title,
              ),
              subtitle: Text(e.location.name),
              onTap: () {
                Navigator.push(
                  context,
                  AppSheetRoute(
                    builder: (_) => DiaryViewerScreen(entryId: e.id),
                  ),
                ).then((_) {
                  if (mounted) {
                    _loadTags();
                    _loadRecent();
                  }
                });
              },
            ),
        ],
      ],
    );
  }
}
