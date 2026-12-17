import 'dart:convert';
import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_block.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../services/context_service.dart';
import '../services/database_service.dart';
import '../services/draft_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../theme/liquid_glass_theme.dart';
import '../utils/date_formatters.dart';
import '../widgets/app_motion.dart';
import '../widgets/diary_block_editor.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/location_picker.dart';
import '../widgets/mood_weather_bar.dart';
import '../widgets/paper_editor_surface.dart';

/// Diary editor tab: Title + reorderable text blocks, date/time picker, Save/Cancel.
class DiaryEditorTab extends StatefulWidget {
  const DiaryEditorTab({
    super.key,
    required this.topic,
    this.entry,
    this.picker,
    this.storage,
    this.pickPhoto,
    this.embedded = false,
  });

  final Topic topic;
  final DiaryEntry? entry;
  final ImagePicker? picker;
  final StorageService? storage;
  final Future<String?> Function()? pickPhoto;
  final bool embedded;

  @override
  State<DiaryEditorTab> createState() => _DiaryEditorTabState();
}

class _SheetTick extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _DiaryEditorTabState extends State<DiaryEditorTab> {
  final _sheetTick = _SheetTick();
  final _bodyFocusNode = FocusNode();

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _sheetTick.tick();
  }

  late final TextEditingController _titleCtrl;
  DateTime _dateTime = DateTime.now();
  final List<DiaryBlock> _blocks = [];
  final DraftService _draft = DraftService();
  Timer? _saveTimer;
  Mood _mood = Mood.neutral;
  String _customMoodLabel = '';
  late final TextEditingController _tagsCtrl;
  List<String> _tags = [];
  bool _hasDraft = false;
  Weather _weather = const Weather(
    condition: WeatherCondition.sunny,
    source: WeatherSource.manual,
  );
  Location _location = const Location(name: '');
  bool _gpsBusy = false;
  bool _photoBusy = false;
  String? _gpsStatus;
  bool _bookmarked = false;
  String? _initialState;
  bool _closing = false;

  String _editorState() => jsonEncode({
    'title': _titleCtrl.text,
    'tags': _currentTags(),
    'date': _dateTime.toIso8601String(),
    'mood': _mood.name,
    'customMood': _customMoodLabel,
    'weather': _weather.toJson(),
    'location': _location.toJson(),
    'bookmark': _bookmarked,
    'blocks': _blocks.map((b) => [b.type.name, b.content]).toList(),
  });

  Future<void> _requestClose() async {
    if (_initialState == null || _closing) return;
    _closing = true;
    if (_editorState() != _initialState) {
      final l10n = AppLocalizations.of(context);
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.discardChangesTitle),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.continueWriting),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.discardChangesAction),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) {
        _closing = false;
        return;
      }
      _saveTimer?.cancel();
      if (widget.entry == null) {
        await _draft.init();
        await _draft.clearDraft(widget.topic.id);
      }
    }
    if (!mounted) return;
    if (widget.embedded) {
      _closing = false;
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _titleCtrl = TextEditingController(text: entry?.title);
    _tagsCtrl = TextEditingController();
    _tags = List<String>.from(entry?.tags ?? const []);
    if (entry != null) {
      _dateTime = entry.createdAt;
      _mood = entry.mood;
      _customMoodLabel = entry.customMoodLabel;
      _weather = entry.weather;
      _location = entry.location;
      _bookmarked = entry.isBookmarked;
      _blocks.addAll(entry.blocks);
      _initialState = _editorState();
    } else {
      _blocks.add(
        const DiaryBlock(position: 0, type: BlockType.text, content: ''),
      );
      _initialState = _editorState();
      _loadDraft();
    }
  }

  @override
  void dispose() {
    _bodyFocusNode.dispose();
    _titleCtrl.dispose();
    _tagsCtrl.dispose();
    _saveTimer?.cancel();
    _sheetTick.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    await _draft.init();
    final draftJson = await _draft.getDraft(widget.topic.id);
    if (draftJson != null && draftJson.isNotEmpty) {
      try {
        final draft = json.decode(draftJson) as Map<String, dynamic>;
        if (!mounted) return;
        setState(() {
          _hasDraft = true;
          _titleCtrl.text = (draft['title'] as String?) ?? _titleCtrl.text;
          _tags = ((draft['tags'] as List?) ?? const [])
              .map((e) => '$e')
              .where((e) => e.isNotEmpty)
              .toList();
          if (draft['mood'] is String) {
            _mood = moodFromName(draft['mood'] as String);
          }
          _customMoodLabel = (draft['customMoodLabel'] as String?) ?? '';
          if (draft['weather'] is Map<String, dynamic>) {
            _weather = Weather.fromJson(
              draft['weather'] as Map<String, dynamic>,
            );
          }
          if (draft['location'] is Map<String, dynamic>) {
            _location = Location.fromJson(
              draft['location'] as Map<String, dynamic>,
            );
          }
          _bookmarked = draft['bookmarked'] == true;
          if (draft['dateTime'] is String) {
            _dateTime =
                DateTime.tryParse(draft['dateTime'] as String) ?? _dateTime;
          }
          if (draft['blocks'] is List) {
            final blockList = draft['blocks'] as List;
            _blocks
              ..clear()
              ..addAll([
                for (var i = 0; i < blockList.length; i++)
                  _blockFromDraft(blockList[i], i),
              ]);
            if (_blocks.isEmpty) {
              _blocks.add(
                const DiaryBlock(
                  position: 0,
                  type: BlockType.text,
                  content: '',
                ),
              );
            }
          }
        });
      } catch (_) {}
    }
    if (mounted) setState(() {});
  }

  DiaryBlock _blockFromDraft(dynamic raw, int i) {
    if (raw is Map<String, dynamic>) {
      final typeName = raw['type'] as String?;
      return DiaryBlock(
        position: i,
        type: typeName == 'photo' ? BlockType.photo : BlockType.text,
        content: '${raw['content'] ?? ''}',
      );
    }
    return DiaryBlock(position: i, type: BlockType.text, content: '$raw');
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_dateTime),
      );
      if (time != null) {
        setState(() {
          _dateTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
        _scheduleAutoSave();
      }
    }
  }

  // Debounced save timer
  void _scheduleAutoSave() {
    if (widget.entry != null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () async {
      if (!mounted) return;
      // Only save if title has content or blocks have content
      if (_titleCtrl.text.trim().isNotEmpty ||
          _blocks.any((b) => b.content.trim().isNotEmpty)) {
        await _saveDraftAndKeepEditor();
      } else {
        await _draft.init();
        await _draft.clearDraft(widget.topic.id);
        if (mounted) setState(() => _hasDraft = false);
      }
    });
  }

  Future<void> _saveDraftAndKeepEditor() async {
    await _draft.init();
    final draftJson = {
      'title': _titleCtrl.text.trim(),
      'tags': _currentTags(),
      'mood': moodToName(_mood),
      'customMoodLabel': _customMoodLabel,
      'weather': _weather.toJson(),
      'location': _location.toJson(),
      'bookmarked': _bookmarked,
      'dateTime': _dateTime.toIso8601String(),
      'blocks': [
        for (final b in _blocks)
          if (b.content.trim().isNotEmpty)
            {'type': b.type.name, 'content': b.content},
      ],
    };
    await _draft.saveDraft(widget.topic.id, json.encode(draftJson));
    if (mounted) setState(() => _hasDraft = true);
  }

  List<String> _currentTags() {
    final extra = parseTagInput(_tagsCtrl.text);
    return {..._tags, ...extra}.toList();
  }

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty &&
        _blocks.every((b) => b.content.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).emptyContent)),
      );
      return;
    }
    _saveTimer?.cancel();
    final svc = context.read<DatabaseService>();
    final now = DateTime.now();
    final saved = DiaryEntry(
      id: widget.entry?.id ?? '',
      topicId: widget.topic.id,
      createdAt: _dateTime,
      updatedAt: now,
      title: _titleCtrl.text.trim(),
      mood: _mood,
      customMoodLabel: _customMoodLabel,
      weather: _weather,
      location: _location,
      blocks: _blocks.where((b) => b.content.trim().isNotEmpty).toList(),
      isBookmarked: _bookmarked,
      tags: _currentTags(),
    );
    if (widget.entry == null) {
      await svc.insertDiaryEntry(saved);
      await _draft.init();
      await _draft.clearDraft(widget.topic.id);
    } else {
      await svc.updateDiaryEntry(saved);
    }
    if (mounted && !widget.embedded && Navigator.canPop(context)) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _discardDraft() async {
    if (widget.entry == null) {
      await _draft.init();
      await _draft.clearDraft(widget.topic.id);
    }
    setState(() {
      _hasDraft = false;
      _titleCtrl.clear();
      _tagsCtrl.clear();
      _tags = [];
      _mood = Mood.neutral;
      _customMoodLabel = '';
      _weather = const Weather(
        condition: WeatherCondition.sunny,
        source: WeatherSource.manual,
      );
      _location = const Location(name: '');
      _bookmarked = false;
      _blocks
        ..clear()
        ..add(const DiaryBlock(position: 0, type: BlockType.text, content: ''));
    });
  }

  Future<String?> _pickDiaryPhoto() async {
    if (widget.pickPhoto != null) return widget.pickPhoto!();
    if (_photoBusy) return null;
    _photoBusy = true;
    try {
      final picker = widget.picker ?? ImagePicker();
      final storage = widget.storage ?? StorageService();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file == null) return null;
      return await storage.saveImageBytes(
        await file.readAsBytes(),
        file.name.contains('.') ? '.${file.name.split('.').last}' : '.jpg',
      );
    } catch (_) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.photoPickError)));
      }
      return null;
    } finally {
      _photoBusy = false;
    }
  }

  String _gpsMessage(AppLocalizations l10n, LocationFetchStatus status) {
    return switch (status) {
      LocationFetchStatus.denied ||
      LocationFetchStatus.deniedForever => l10n.gpsPermissionDenied,
      LocationFetchStatus.serviceDisabled => l10n.gpsDisabled,
      LocationFetchStatus.timeout => l10n.gpsTimeout,
      _ => l10n.gpsUnavailable,
    };
  }

  Future<void> _applyGps(ContextService? ctx) async {
    if (ctx == null || _gpsBusy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _gpsBusy = true;
      _gpsStatus = l10n.gpsFetching;
      if (_location.name.isEmpty) {
        _location = const Location(name: ' ');
      }
    });
    try {
      final result = await ctx.fetchCurrentLocation(
        detailedAddress: ctx.locationDetailedEnabled,
      );
      if (!mounted) return;
      if (result.location != null) {
        setState(() {
          _location = result.location!;
          _gpsStatus = null;
        });
        _scheduleAutoSave();
        final lat = result.location!.latitude;
        final lon = result.location!.longitude;
        if (ctx.weatherAutoEnabled && lat != null && lon != null) {
          final weather = await ctx.fetchWeatherAuto(lat, lon);
          if (weather != null && mounted) {
            setState(() => _weather = weather);
            _scheduleAutoSave();
          }
        }
      } else {
        setState(() => _gpsStatus = _gpsMessage(l10n, result.status));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _gpsStatus = l10n.gpsUnavailable);
      }
    } finally {
      if (mounted) setState(() => _gpsBusy = false);
    }
  }

  ContextService? _ctxOf(BuildContext context) {
    try {
      return context.read<ContextService>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _onWeatherChanged(Weather w, ContextService? ctx) async {
    if (w.source == WeatherSource.auto && ctx != null) {
      final lat = _location.latitude;
      final lon = _location.longitude;
      if (lat != null && lon != null) {
        final auto = await ctx.fetchWeatherAuto(lat, lon);
        if (auto != null && mounted) {
          setState(() => _weather = auto);
          _scheduleAutoSave();
          return;
        }
      }
    }
    setState(() => _weather = w);
    _scheduleAutoSave();
  }

  Widget _moodWeatherBar(BuildContext context) {
    final ctx = _ctxOf(context);
    return MoodWeatherBar(
      mood: _mood,
      customMoodLabel: _customMoodLabel,
      weather: _weather,
      location: _location,
      weatherAutoEnabled: ctx?.weatherAutoEnabled ?? false,
      locationDetailedEnabled: ctx?.locationDetailedEnabled ?? false,
      onMoodChanged: (m) {
        setState(() => _mood = m);
        _scheduleAutoSave();
      },
      onCustomMoodLabelChanged: (s) {
        setState(() => _customMoodLabel = s);
        _scheduleAutoSave();
      },
      onWeatherChanged: (w) => _onWeatherChanged(w, ctx),
      gpsBusy: _gpsBusy,
      gpsStatus: _gpsStatus,
      onLocationToggle: (on) {
        if (!on) {
          setState(() {
            _location = const Location(name: '');
            _gpsStatus = null;
          });
          _scheduleAutoSave();
          return;
        }
        _applyGps(ctx);
      },
      onRefreshGps: () => _applyGps(ctx),
      onEditLocation: () async {
        final result = await showDialog<Location>(
          context: context,
          builder: (_) => LocationPicker(
            initial: _location,
            detailedEnabled: ctx?.locationDetailedEnabled ?? false,
            contextService: ctx,
          ),
        );
        if (result != null && mounted) {
          setState(() => _location = result);
          _scheduleAutoSave();
        }
      },
      onDetailedChanged: (v) async {
        await ctx?.setLocationDetailedEnabled(v);
        setState(() {});
      },
    );
  }

  Future<void> _openToolSheet(WidgetBuilder child) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: ListenableBuilder(
            listenable: _sheetTick,
            builder: (_, _) => SingleChildScrollView(child: child(ctx)),
          ),
        ),
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color accent,
  }) {
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(icon, size: 16, color: accent),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontFamily: AppTheme.fontFamily),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    final glass = LiquidGlassTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final tags = _currentTags();
    final header = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.diaryHeaderHorizontalPadding,
        vertical: 8,
      ),
      child: Row(
        children: [
          LiquidGlassIconButton(
            icon: Icons.close,
            tooltip: l10n.closeLabel,
            onPressed: _requestClose,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  widget.entry == null ? l10n.newMemory : l10n.editDiary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                InkWell(
                  onTap: _pickDateTime,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateFormatters.fullDateTime(context, _dateTime),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          size: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.saveLabel,
            onPressed: _save,
            style: IconButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.check),
          ),
        ],
      ),
    );

    final body = PaperEditorSurface(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 96),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 96).clamp(0, double.infinity),
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_location.name.trim().isNotEmpty ||
                      tags.isNotEmpty ||
                      _bookmarked)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (_location.name.trim().isNotEmpty)
                            _chip(
                              icon: Icons.place_outlined,
                              label: _location.name,
                              accent: theme.accent,
                            ),
                          _chip(
                            icon: weatherConditionIcon(_weather.condition),
                            label: weatherConditionLabel(
                              l10n,
                              _weather.condition,
                            ),
                            accent: theme.accent,
                          ),
                          _chip(
                            icon: Icons.mood_outlined,
                            label: _customMoodLabel.isNotEmpty
                                ? _customMoodLabel
                                : l10n.moodLabel,
                            accent: theme.accent,
                          ),
                          for (final tag in tags)
                            _chip(
                              icon: Icons.local_offer_outlined,
                              label: tag,
                              accent: theme.accent,
                            ),
                        ],
                      ),
                    ),
                  Material(
                    color: glass.sheetBackground,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.diaryContentHorizontalPadding,
                        12,
                        AppTheme.diaryContentHorizontalPadding,
                        16,
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _titleCtrl,
                            textAlign: TextAlign.start,
                            onChanged: (_) => _scheduleAutoSave(),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              hintText: l10n.titleHint,
                              hintStyle: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                          DiaryBlockEditor(
                            bodyFocusNode: _bodyFocusNode,
                            blocks: _blocks,
                            onBlocksChanged: (newBlocks) {
                              setState(
                                () => _blocks
                                  ..clear()
                                  ..addAll(newBlocks),
                              );
                              _scheduleAutoSave();
                            },
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final tag in _tags)
                                  InputChip(
                                    label: Text('#$tag'),
                                    onDeleted: () {
                                      setState(() => _tags.remove(tag));
                                      _scheduleAutoSave();
                                    },
                                  ),
                              ],
                            ),
                          ),
                          TextField(
                            key: const Key('tags_input'),
                            controller: _tagsCtrl,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) {
                              _scheduleAutoSave();
                              setState(() {});
                            },
                            onSubmitted: (raw) {
                              final extra = parseTagInput(raw);
                              if (extra.isEmpty) return;
                              setState(() {
                                _tags = {..._tags, ...extra}.toList();
                                _tagsCtrl.clear();
                              });
                              _scheduleAutoSave();
                            },
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: l10n.tagsLabel,
                              hintStyle: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                          if (widget.entry == null && _hasDraft)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                key: const Key('discard_draft'),
                                onPressed: _discardDraft,
                                child: Text(l10n.discardDraft),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      key: const Key('body_focus_area'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (!_blocks.any(
                          (block) => block.type == BlockType.text,
                        )) {
                          setState(
                            () => _blocks.add(
                              DiaryBlock(
                                position: _blocks.length,
                                type: BlockType.text,
                                content: '',
                              ),
                            ),
                          );
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _bodyFocusNode.requestFocus();
                          });
                        } else {
                          _bodyFocusNode.requestFocus();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Widget toolIcon({
      required IconData icon,
      required String tooltip,
      required VoidCallback onPressed,
      Key? key,
      bool active = false,
    }) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            key: key,
            tooltip: tooltip,
            onPressed: onPressed,
            color: active ? Theme.of(context).colorScheme.primary : null,
            icon: Icon(icon),
          ),
          if (active)
            Positioned(
              right: 10,
              top: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.accent,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox(width: 7, height: 7),
              ),
            ),
        ],
      );
    }

    final toolbar = Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: LiquidGlassPill(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              toolIcon(
                icon: Icons.mood_outlined,
                tooltip: l10n.moodLabel,
                active: true,
                onPressed: () =>
                    _openToolSheet((_) => _moodWeatherBar(context)),
              ),
              toolIcon(
                icon: Icons.place_outlined,
                tooltip: l10n.locationLabel,
                active: _location.name.trim().isNotEmpty,
                onPressed: () =>
                    _openToolSheet((_) => _moodWeatherBar(context)),
              ),
              toolIcon(
                icon: Icons.wb_cloudy_outlined,
                tooltip: l10n.weatherLabel,
                active: true,
                onPressed: () =>
                    _openToolSheet((_) => _moodWeatherBar(context)),
              ),
              toolIcon(
                icon: _bookmarked ? Icons.bookmark : Icons.bookmark_outline,
                tooltip: l10n.bookmarkLabel,
                active: _bookmarked,
                onPressed: () {
                  setState(() => _bookmarked = !_bookmarked);
                  _scheduleAutoSave();
                },
              ),
              toolIcon(
                key: const Key('add_photo_block'),
                icon: Icons.photo_outlined,
                tooltip: l10n.gallery,
                active: _blocks.any((b) => b.type == BlockType.photo),
                onPressed: () async {
                  final path = await _pickDiaryPhoto();
                  if (!mounted || path == null || path.isEmpty) return;
                  setState(() {
                    _blocks.add(
                      DiaryBlock(
                        position: _blocks.length,
                        type: BlockType.photo,
                        content: path,
                      ),
                    );
                  });
                  _scheduleAutoSave();
                },
              ),
              toolIcon(
                icon: Icons.local_offer_outlined,
                tooltip: l10n.tagsLabel,
                active: tags.isNotEmpty,
                onPressed: () => _openToolSheet(
                  (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final tag in _tags)
                            InputChip(
                              label: Text('#$tag'),
                              onDeleted: () {
                                setState(() => _tags.remove(tag));
                                _scheduleAutoSave();
                              },
                            ),
                        ],
                      ),
                      TextField(
                        key: const Key('tags_input_sheet'),
                        controller: _tagsCtrl,
                        onChanged: (_) => _scheduleAutoSave(),
                        onSubmitted: (raw) {
                          final extra = parseTagInput(raw);
                          if (extra.isEmpty) return;
                          setState(() {
                            _tags = {..._tags, ...extra}.toList();
                            _tagsCtrl.clear();
                          });
                          _scheduleAutoSave();
                        },
                        decoration: InputDecoration(
                          hintText: l10n.tagsLabel,
                          prefixIcon: const Icon(Icons.local_offer_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final scaffold = Scaffold(
      backgroundColor: glass.sheetBackground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                header,
                Expanded(child: body),
              ],
            ),
            toolbar,
          ],
        ),
      ),
    );

    if (widget.embedded) return scaffold;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _requestClose();
      },
      child: SheetDismissible(child: scaffold),
    );
  }
}
