import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/diary_entry.dart';
import '../models/topic.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_formatters.dart';
import '../widgets/calendar_day_marker.dart';
import '../widgets/diary_card.dart';
import '../widgets/app_motion.dart';
import 'diary_viewer_screen.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({
    super.key,
    required this.topic,
    this.initialMonth,
    this.initialSelectedDay,
    this.onDayChosen,
    this.onClearFilter,
  });

  final Topic topic;
  final DateTime? initialMonth;
  final DateTime? initialSelectedDay;
  final ValueChanged<DateTime>? onDayChosen;
  final VoidCallback? onClearFilter;

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  late DateTime _month;
  DateTime? _selected;
  double _dragDistance = 0;
  Stream<List<DiaryEntry>>? _entries;

  void _changeMonth(int direction) {
    setState(() {
      _month = DateTime(_month.year, _month.month + direction);
    });
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final seed = widget.initialSelectedDay ?? widget.initialMonth ?? now;
    _month = DateTime(seed.year, seed.month);
    _selected =
        widget.initialSelectedDay ??
        (seed.year == now.year && seed.month == now.month
            ? DateTime(now.year, now.month, now.day)
            : null);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _entries ??= context.read<DatabaseService>().watchDiaryEntries(
      widget.topic.id,
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<AppTheme>();
    return StreamBuilder<List<DiaryEntry>>(
      stream: _entries,
      builder: (context, snapshot) {
        final entries = snapshot.data ?? [];
        final marked = <int>{};
        for (final e in entries) {
          if (e.createdAt.year == _month.year &&
              e.createdAt.month == _month.month) {
            marked.add(e.createdAt.day);
          }
        }
        final selectedDay = _selected;
        final dayEntries = selectedDay == null
            ? const <DiaryEntry>[]
            : entries.where((e) => _sameDay(e.createdAt, selectedDay)).toList();

        final firstWeekday = DateTime(_month.year, _month.month, 1).weekday;
        final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
        final cells = <Widget>[];
        for (var i = 1; i < firstWeekday; i++) {
          cells.add(const SizedBox.shrink());
        }
        for (var day = 1; day <= daysInMonth; day++) {
          final date = DateTime(_month.year, _month.month, day);
          final isSelected = selectedDay != null && _sameDay(date, selectedDay);
          final hasEntry = marked.contains(day);
          final isToday = _sameDay(date, DateTime.now());
          final colors = Theme.of(context).colorScheme;
          cells.add(
            InkWell(
              onTap: () {
                setState(() => _selected = date);
                widget.onDayChosen?.call(date);
              },
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const SizedBox(width: 36, height: 36),
                    if (isSelected) CalendarDayMarker(color: colors.primary),
                    if (isToday && !isSelected)
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.primary),
                        ),
                      ),
                    Text(
                      '$day',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13,
                        height: 1.1,
                        fontWeight: isToday || isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? colors.onPrimary
                            : isToday
                            ? colors.primary
                            : colors.onSurface,
                      ),
                    ),
                    if (hasEntry && !isSelected)
                      Positioned(
                        top: 27,
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        return Column(
          children: [
            if (widget.onClearFilter != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: widget.onClearFilter,
                  child: Text(AppLocalizations.of(context).clearDayFilter),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _changeMonth(-1),
                ),
                Text(
                  DateFormatters.monthYear(context, _month),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontFamily: AppTheme.fontFamily,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
            Row(
              children: [
                for (var day = 0; day < 7; day++)
                  Expanded(
                    child: Center(
                      child: Text(
                        DateFormatters.weekdayAbbrev(
                          context,
                          DateTime(2024, 1, 1 + day),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Expanded(
              flex: 3,
              child: GestureDetector(
                onHorizontalDragStart: (_) => _dragDistance = 0,
                onHorizontalDragUpdate: (details) =>
                    _dragDistance += details.delta.dx,
                onHorizontalDragEnd: (_) {
                  if (_dragDistance.abs() >= AppTheme.monthSwipeThreshold) {
                    _changeMonth(_dragDistance < 0 ? 1 : -1);
                  }
                },
                child: AnimatedSwitcher(
                  duration:
                      theme.reduceMotion ||
                          MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : appMotionDuration,
                  transitionBuilder: motionSwitcherTransition,
                  child: KeyedSubtree(
                    key: ValueKey(_month),
                    child: GridView.count(
                      key: const Key('calendar_grid'),
                      crossAxisCount: 7,
                      childAspectRatio: 1.2,
                      children: cells,
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              flex: 2,
              child: selectedDay == null
                  ? Center(
                      child: Text(
                        AppLocalizations.of(context).pickADay,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontFamily: AppTheme.fontFamily),
                      ),
                    )
                  : dayEntries.isEmpty
                  ? Center(
                      child: Text(
                        AppLocalizations.of(context).noDiaryOnDay,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontFamily: AppTheme.fontFamily),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final e in dayEntries)
                          DiaryCard(
                            entry: e,
                            onTap: () {
                              Navigator.push(
                                context,
                                AppSheetRoute(
                                  builder: (_) =>
                                      DiaryViewerScreen(entryId: e.id),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}
