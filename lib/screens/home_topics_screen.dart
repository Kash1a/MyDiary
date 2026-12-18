import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../widgets/add_topic_dialog.dart';
import '../widgets/profile_header.dart';
import '../widgets/app_motion.dart';
import '../widgets/appearance_background.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/topic_list_item.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'topic_diary_screen.dart';

class HomeTopicsScreen extends StatefulWidget {
  const HomeTopicsScreen({super.key, this.openNewEntry = false});

  final bool openNewEntry;

  @override
  State<HomeTopicsScreen> createState() => _HomeTopicsScreenState();
}

class _HomeTopicsScreenState extends State<HomeTopicsScreen> {
  String _filter = '';
  bool _openedNewEntry = false;
  Stream<List<Topic>>? _topics;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _topics ??= context.read<DatabaseService>().watchTopics();
  }

  @override
  void initState() {
    super.initState();
    if (widget.openNewEntry) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openNewEntry());
    }
  }

  Future<void> _openNewEntry() async {
    if (_openedNewEntry || !mounted) return;
    _openedNewEntry = true;
    final topics = await context.read<DatabaseService>().getAllTopics();
    final diary = topics.where((t) => t.type == TopicType.diary);
    if (diary.isEmpty || !mounted) return;
    await Navigator.push(
      context,
      AppPageRoute(
        builder: (_) => TopicDiaryScreen(topic: diary.first, initialTab: 2),
      ),
    );
  }

  void _onTopicTap(Topic topic) {
    if (topic.type != TopicType.diary) return;
    Navigator.push(
      context,
      AppPageRoute(builder: (_) => TopicDiaryScreen(topic: topic)),
    );
  }

  void _onMenu(String value) {
    if (value == 'settings') {
      Navigator.push(
        context,
        AppPageRoute(builder: (_) => const SettingsScreen()),
      );
      return;
    }
    if (value == 'add_topic') {
      showDialog<void>(
        context: context,
        builder: (_) => const AddTopicDialog(),
      );
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$value (placeholder)')));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = LiquidGlassTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: glass.canvasGradient),
      child: AppearanceBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            foregroundColor: AppTheme.textPrimary,
            elevation: 0,
            title: Text(
              l10n.appTitle,
              style: const TextStyle(fontFamily: AppTheme.fontFamily),
            ),
            actions: [
              LiquidGlassIconButton(
                key: const Key('open_search'),
                icon: Icons.search,
                tooltip: l10n.searchLabel,
                onPressed: () {
                  Navigator.push(
                    context,
                    LiquidGlassSheetRoute<void>(
                      builder: (_) => const SearchScreen(),
                    ),
                  );
                },
              ),
              PopupMenuButton<String>(
                key: const Key('home_menu'),
                onSelected: _onMenu,
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'settings', child: Text(l10n.settings)),
                  PopupMenuItem(
                    key: const Key('add_topic_menu_item'),
                    value: 'add_topic',
                    child: Text(l10n.addTopic),
                  ),
                  PopupMenuItem(value: 'security', child: Text(l10n.security)),
                  PopupMenuItem(value: 'backup', child: Text(l10n.backup)),
                  PopupMenuItem(value: 'about', child: Text(l10n.about)),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: TextField(
                  onChanged: (value) => setState(() => _filter = value),
                  style: TextStyle(fontSize: AppTheme.inputFontSize(16)),
                  decoration: InputDecoration(
                    hintText: l10n.searchTopics,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(glass.cardRadius),
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: ProfileHeader(),
              ),
              Expanded(
                child: StreamBuilder<List<Topic>>(
                  stream: _topics,
                  builder: (context, snapshot) {
                    final topics = (snapshot.data ?? const <Topic>[])
                        .where((t) => t.type == TopicType.diary)
                        .toList();
                    final q = _filter.toLowerCase();
                    final filtered = q.isEmpty
                        ? topics
                        : topics
                              .where(
                                (t) =>
                                    t.title.toLowerCase().contains(q) ||
                                    t.subtitle.toLowerCase().contains(q),
                              )
                              .toList();
                    final Widget content;
                    if (filtered.isEmpty) {
                      content = Center(
                        child: Text(
                          l10n.noTopics,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    } else {
                      content = ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, i) => TopicListItem(
                          topic: filtered[i],
                          onTap: () => _onTopicTap(filtered[i]),
                        ),
                      );
                    }
                    return AnimatedSwitcher(
                      duration: motionDuration(context),
                      transitionBuilder: motionSwitcherTransition,
                      child: KeyedSubtree(
                        key: ValueKey(filtered.isEmpty),
                        child: content,
                      ),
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
