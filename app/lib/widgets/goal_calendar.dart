import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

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

/// Room for the tallest plant above the day number.
const double _cellHeight = 58;

/// The whole entrance, first sprout to last.
const _sproutDuration = Duration(milliseconds: 500);

/// Month "garden" that marks the days a goal was done. Only displays: the days
/// come from the check-ins (activity) or the caller decides what "done" means.
///
/// Every done day is a sprout that grows with the run of days behind it, and
/// consecutive days of a week are tied together by a vine.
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

class _GoalCalendarState extends State<GoalCalendar>
    with SingleTickerProviderStateMixin {
  late DateTime _month = DateTime(widget.today.year, widget.today.month);

  late final AnimationController _sprout = AnimationController(
    vsync: this,
    duration: _sproutDuration,
  );
  bool _sproutStarted = false;

  bool get _canGoBack =>
      _month.isAfter(DateTime(widget.firstDay.year, widget.firstDay.month));
  bool get _canGoForward =>
      _month.isBefore(DateTime(widget.today.year, widget.today.month));

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _sprout.value = 1;
    } else if (!_sproutStarted) {
      _sprout.forward();
    }
    // Once per visit: changing the month must not replay the entrance.
    _sproutStarted = true;
  }

  @override
  void dispose() {
    _sprout.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    // DateTime.weekday: Monday = 1, so the grid starts on Monday.
    final leadingBlanks = DateTime(_month.year, _month.month).weekday - 1;
    final done = {for (final day in widget.doneDays) dayOnly(day)};

    return Column(
      children: [
        Row(
          children: [
            _monthArrow(
              tooltip: 'Luna trecută',
              icon: PhosphorIconsDuotone.caretLeft,
              onPressed: _canGoBack ? () => _shift(-1) : null,
            ),
            Expanded(
              child: Text(
                '${_monthNames[_month.month - 1]} ${_month.year}',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(color: tokens.ink),
              ),
            ),
            _monthArrow(
              tooltip: 'Luna următoare',
              icon: PhosphorIconsDuotone.caretRight,
              onPressed: _canGoForward ? () => _shift(1) : null,
            ),
          ],
        ),
        const SizedBox(height: HermesSpace.xs),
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
        GridView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          // A fixed height keeps the month compact on wide screens too. No
          // horizontal gap, so the vine halves of two cells meet.
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: _cellHeight,
            mainAxisSpacing: HermesSpace.xs,
          ),
          children: [
            for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
            for (var number = 1; number <= daysInMonth; number++)
              _dayCell(
                DateTime(_month.year, _month.month, number),
                done,
                daysInMonth,
              ),
          ],
        ),
      ],
    );
  }

  Widget _monthArrow({
    required String tooltip,
    required PhosphorDuotoneIconData icon,
    required VoidCallback? onPressed,
  }) {
    final tokens = HermesTokens.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: PhosphorIcon(
        icon,
        color: onPressed == null
            ? tokens.mutedInk.withValues(alpha: 0.35)
            : tokens.ink,
        duotoneSecondaryOpacity: 0.25,
      ),
    );
  }

  Widget _dayCell(DateTime day, Set<DateTime> done, int daysInMonth) {
    final today = dayOnly(widget.today);
    final isDone = done.contains(day);
    final isPast = day.isBefore(today);
    // Screen-limit goals get no marked days at all: without this check every
    // past day of theirs would wrongly read as missed.
    final isMissed =
        !isDone &&
        isPast &&
        !day.isBefore(dayOnly(widget.firstDay)) &&
        done.isNotEmpty;
    final streak = _streakEndingAt(day, done);

    bool joins(int offset) {
      final other = DateTime(day.year, day.month, day.day + offset);
      final sameRow = offset < 0
          ? day.weekday != DateTime.monday
          : day.weekday != DateTime.sunday;
      return isDone &&
          sameRow &&
          other.month == day.month &&
          done.contains(other);
    }

    // Later days start a little after earlier ones.
    final start = (day.day - 1) / daysInMonth * 0.5;

    return _DayCell(
      key: ValueKey(day),
      day: day,
      label: _semanticsLabel(
        day,
        isDone: isDone,
        isMissed: isMissed,
        isToday: day == today,
        isFuture: day.isAfter(today),
        streak: streak,
      ),
      painter: CalendarDayPainter(
        tokens: HermesTokens.of(context),
        streak: streak,
        isToday: day == today,
        isMissed: isMissed,
        joinsPrevious: joins(-1),
        joinsNext: joins(1),
        growth: CurvedAnimation(
          parent: _sprout,
          curve: Interval(start, start + 0.5, curve: HermesMotion.easeOut),
        ),
      ),
      isMuted: day.isAfter(today) || (!isDone && day != today && !isMissed),
    );
  }

  /// Run of done days ending on [day] (0 when [day] is not done). Only sizes
  /// the drawing: the streak shown as text still comes from `/stats`.
  int _streakEndingAt(DateTime day, Set<DateTime> done) {
    var streak = 0;
    while (done.contains(DateTime(day.year, day.month, day.day - streak))) {
      streak++;
    }
    return streak;
  }

  String _semanticsLabel(
    DateTime day, {
    required bool isDone,
    required bool isMissed,
    required bool isToday,
    required bool isFuture,
    required int streak,
  }) {
    final parts = [
      '${day.day} ${_monthNames[day.month - 1].toLowerCase()}',
      if (isToday) 'azi',
      if (isDone) ...[
        'bifat',
        streak == 1 ? 'seria 1 zi' : 'seria $streak zile',
      ],
      if (isMissed) 'ratat',
      if (isFuture) 'viitor',
    ];
    return parts.join(', ');
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.label,
    required this.painter,
    required this.isMuted,
  });

  final DateTime day;
  final String label;
  final CalendarDayPainter painter;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final isStrong = painter.streak > 0 || painter.isToday;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: painter,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '${day.day}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isStrong
                      ? tokens.ink
                      : tokens.mutedInk.withValues(alpha: isMuted ? 0.6 : 1),
                  fontWeight: isStrong ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws one day of the garden: today's ring, the vine, and either a sprout
/// (done) or a crumb of soil (missed). The day number is a normal [Text].
@visibleForTesting
class CalendarDayPainter extends CustomPainter {
  CalendarDayPainter({
    required this.tokens,
    required this.streak,
    required this.isToday,
    required this.isMissed,
    required this.joinsPrevious,
    required this.joinsNext,
    required this.growth,
  }) : super(repaint: growth);

  final HermesTokens tokens;

  /// Run of done days ending here; 0 means the day is not done.
  final int streak;
  final bool isToday;
  final bool isMissed;
  final bool joinsPrevious;
  final bool joinsNext;

  /// Entrance progress of this day's sprout, from 0 to 1.
  final Animation<double> growth;

  bool get hasSprout => streak > 0;
  bool get hasFlower => streak >= 7;

  /// Room kept under the soil line for the day number.
  static const double _numberHeight = 19;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = Offset(size.width / 2, size.height - _numberHeight);
    final shown = growth.value;

    if (isToday) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1.5),
          const Radius.circular(HermesRadius.badge),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = tokens.accent,
      );
    }

    if (isMissed) {
      canvas.drawOval(
        Rect.fromCenter(center: ground, width: 7, height: 4.5),
        Paint()..color = Color.lerp(tokens.sand, tokens.accent, 0.35)!,
      );
    }

    if (!hasSprout || shown <= 0) return;

    _paintVine(canvas, size, ground, shown);

    canvas.save();
    // The sprout rises out of the soil: it scales from its own base.
    canvas.translate(ground.dx, ground.dy);
    final scale = 0.4 + 0.6 * shown;
    canvas.scale(scale * math.min(1.0, size.width / 52));
    _paintPlant(canvas, shown);
    canvas.restore();
  }

  void _paintVine(Canvas canvas, Size size, Offset ground, double shown) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = tokens.success.withValues(alpha: 0.85 * shown);
    // Each cell draws half a wave up to its edge, so neighbours join smoothly.
    if (joinsPrevious) {
      canvas.drawPath(
        Path()
          ..moveTo(0, ground.dy)
          ..quadraticBezierTo(
            ground.dx * 0.5,
            ground.dy - 4,
            ground.dx,
            ground.dy,
          ),
        paint,
      );
    }
    if (joinsNext) {
      canvas.drawPath(
        Path()
          ..moveTo(ground.dx, ground.dy)
          ..quadraticBezierTo(
            ground.dx * 1.5,
            ground.dy + 4,
            size.width,
            ground.dy,
          ),
        paint,
      );
    }
  }

  /// Draws with the soil point at the origin, growing towards negative y.
  void _paintPlant(Canvas canvas, double shown) {
    final height = switch (streak) {
      1 => 10.0,
      2 => 13.0,
      < 7 => 16.0 + (streak - 3),
      _ => 22.0,
    };
    final stemColor = tokens.successInk.withValues(alpha: shown);
    final leafColor = tokens.success.withValues(alpha: shown);
    final top = Offset(1, -height);

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-2.5, -height * 0.55, top.dx, top.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = stemColor,
    );

    if (streak < 3) {
      // A closed bud: one teardrop on the tip.
      _paintLeaf(canvas, top, -math.pi / 2 + 0.2, 7, leafColor);
      return;
    }

    final leafLength = streak < 7 ? 10.0 : 11.0;
    if (hasFlower) {
      _paintLeaf(
        canvas,
        Offset(-1, -height * 0.4),
        -math.pi * 0.86,
        leafLength,
        leafColor,
      );
      _paintLeaf(
        canvas,
        Offset(-0.7, -height * 0.55),
        -math.pi * 0.14,
        leafLength,
        leafColor,
      );
      _paintFlower(canvas, top, shown);
    } else {
      _paintLeaf(canvas, top, -math.pi * 0.83, leafLength, leafColor);
      _paintLeaf(canvas, top, -math.pi * 0.17, leafLength, leafColor);
    }
  }

  void _paintLeaf(
    Canvas canvas,
    Offset base,
    double angle,
    double length,
    Color color,
  ) {
    final half = length * 0.34;
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(length * 0.45, -half * 1.4, length, 0)
        ..quadraticBezierTo(length * 0.45, half * 1.4, 0, 0),
      Paint()..color = color,
    );
    canvas.restore();
  }

  void _paintFlower(Canvas canvas, Offset center, double shown) {
    final petal = Paint()..color = tokens.accent.withValues(alpha: shown);
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / 5;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * 3.2,
        2.5,
        petal,
      );
    }
    canvas.drawCircle(
      center,
      1.8,
      Paint()..color = tokens.sand.withValues(alpha: shown),
    );
  }

  @override
  bool shouldRepaint(CalendarDayPainter old) =>
      old.tokens != tokens ||
      old.streak != streak ||
      old.isToday != isToday ||
      old.isMissed != isMissed ||
      old.joinsPrevious != joinsPrevious ||
      old.joinsNext != joinsNext ||
      old.growth != growth;
}
