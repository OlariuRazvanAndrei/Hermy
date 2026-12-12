import 'package:material_ui/material_ui.dart';

import '../models/json_utils.dart';
import '../theme.dart';

const _monthNames = [
  'Ianuarie',
  'Februarie',
  'Martie',
  'Aprilie',
  'Mai',
  'Iunie',
  'Iulie',
  'August',
  'Septembrie',
  'Octombrie',
  'Noiembrie',
  'Decembrie',
];
const _weekdayInitials = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/// Month grid that marks the days a goal was done. Only displays: the days
/// come from the check-ins (activity) or the caller decides what "done" means.
class GoalCalendar extends StatefulWidget {
  const GoalCalendar({
    super.key,
    required this.doneDays,
    required this.today,
    required this.firstDay,
  });

  /// Days (time part ignored) that count as done.
  final Set<DateTime> doneDays;
  final DateTime today;

  /// The goal's start date: the calendar does not go back before its month.
  final DateTime firstDay;

  @override
  State<GoalCalendar> createState() => _GoalCalendarState();
}

class _GoalCalendarState extends State<GoalCalendar> {
  late DateTime _month = DateTime(widget.today.year, widget.today.month);

  bool get _canGoBack =>
      _month.isAfter(DateTime(widget.firstDay.year, widget.firstDay.month));
  bool get _canGoForward =>
      _month.isBefore(DateTime(widget.today.year, widget.today.month));

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // DateTime.weekday: Monday = 1, so the grid starts on Monday.
    final leadingBlanks = DateTime(_month.year, _month.month).weekday - 1;
    final today = dayOnly(widget.today);
    final done = {for (final day in widget.doneDays) dayOnly(day)};

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Luna trecută',
              onPressed: _canGoBack ? () => _shift(-1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_monthNames[_month.month - 1]} ${_month.year}',
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(color: tokens.ink),
              ),
            ),
            IconButton(
              tooltip: 'Luna următoare',
              onPressed: _canGoForward ? () => _shift(1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final initial in _weekdayInitials)
              Expanded(
                child: Center(
                  child: Text(
                    initial,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.mutedInk,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: HermesSpace.xs),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: HermesSpace.xs,
          crossAxisSpacing: HermesSpace.xs,
          children: [
            for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
            for (var dayNumber = 1; dayNumber <= daysInMonth; dayNumber++)
              _DayCell(
                dayNumber: dayNumber,
                isDone: done.contains(
                  DateTime(_month.year, _month.month, dayNumber),
                ),
                isToday:
                    DateTime(_month.year, _month.month, dayNumber) == today,
              ),
          ],
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.dayNumber,
    required this.isDone,
    required this.isToday,
  });

  final int dayNumber;
  final bool isDone;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Semantics(
      label: isDone ? 'Ziua $dayNumber, bifată' : 'Ziua $dayNumber',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone ? tokens.success : null,
            border: isToday
                ? Border.all(color: tokens.action, width: 1.5)
                : null,
          ),
          child: Center(
            child: Text(
              '$dayNumber',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: isDone ? tokens.onSuccess : tokens.ink),
            ),
          ),
        ),
      ),
    );
  }
}
