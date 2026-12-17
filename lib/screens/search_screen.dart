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
import '../widgets/tag_chip.dart';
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
  bool _matchAll = true;
  List<String> _allTags = [];
  List<DiaryEntry> _allDiaries = [];

  @override
  void initState() {
    super.initState();
    _loadRecent();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTags());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    final db = context.read<DatabaseService>();
    final diaries = await db.getAllDiaryEntries();
    final tags = <String>{};
    for (final e in diaries) {
      tags.addAll(e.tags);
    }
    if (!mounted) return;
    setState(() {
      _allDiaries = diaries;
      _allTags = tags.toList()..sort();
    });
  }

  Future<void> _loadRecent() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_recentKey);
    if (raw == null) return;
    setState(() {
      _recent = (jsonDecode(raw) as List).cast<String>();
    });
  }

  Future<void> _saveRecent(String q) async {
    final next = [q, ..._recent.where((e) => e != q)].take(8).toList();
    _recent = next;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_recentKey, jsonEncode(next));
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
    return SearchService.filterByTags(
      base,
      _selectedTags.toList(),
      matchAll: _matchAll,
    );
  }

  @override
  Widget build(BuildContext context) {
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
          leading: LiquidGlassIconButton(
            icon: Icons.arrow_back,
            tooltip: AppLocalizations.of(context).closeLabel,
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Text(
            AppLocalizations.of(context).searchLabel,
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                key: const Key('search_field'),
                controller: _ctrl,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context).searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            if (_allTags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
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
                        const Spacer(),
                        TextButton(
                          key: const Key('tag_match_mode'),
                          onPressed: () =>
                              setState(() => _matchAll = !_matchAll),
                          child: Text(_matchAll ? 'AND' : 'OR'),
                        ),
                      ],
                    ),
                    Wrap(
                      children: [
                        for (final tag in _allTags)
                          TagChip(
                            key: Key('tag_filter_$tag'),
                            label: tag,
                            selected: _selectedTags.contains(tag),
                            onTap: () {
                              setState(() {
                                if (!_selectedTags.add(tag)) {
                                  _selectedTags.remove(tag);
                                }
                              });
                            },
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
                    !_searched && _selectedTags.isEmpty
                        ? 'recent'
                        : _searched && _result.isEmpty && _selectedTags.isEmpty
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
    final filtering = _selectedTags.isNotEmpty;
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              AppLocalizations.of(context).recentSearch,
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
          ),
          for (final q in _recent)
            ListTile(
              title: Text(q),
              leading: const Icon(Icons.history),
              onTap: () {
                _ctrl.text = q;
                _debounce?.cancel();
                _run(q, ++_searchGeneration);
              },
            ),
        ],
      );
    }
    if (_searched && _result.isEmpty && !filtering) {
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
                );
              },
            ),
        ],
      ],
    );
  }
}
