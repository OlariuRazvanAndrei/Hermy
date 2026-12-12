import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import '../services/api_service.dart' show prettyMinutes;
import '../theme.dart';

/// 7-day botanical chart showing reclaimed time per day (`baseline - screen`,
/// minimum 0) drawn entirely in code with [CustomPainter].
///
/// Oldest day sits on the left, today ("Azi") highlighted on the right:
/// - 0 reclaimed minutes -> a tiny emerging bud.
/// - More reclaimed time -> a taller curved stem with lush alternating leaves.
/// - Days without recorded screen time -> an empty slot with a dotted pot.
///
/// Plays a single staggered growth animation (~600 ms) when the screen appears
/// and renders at full height immediately under `MediaQuery.disableAnimations`.
class ScreenTimeWeekChart extends StatefulWidget {
  const ScreenTimeWeekChart({
    super.key,
    required this.entries,
    required this.today,
    required this.baselineMinutes,
  });

  final List<ScreenTimeEntry> entries;
  final DateTime today;
  final int baselineMinutes;

  @override
  State<ScreenTimeWeekChart> createState() => ScreenTimeWeekChartState();
}

@visibleForTesting
class ScreenTimeWeekChartState extends State<ScreenTimeWeekChart>
    with SingleTickerProviderStateMixin {
  static const List<String> _shortWeekdays = [
    'Lu',
    'Ma',
    'Mi',
    'Jo',
    'Vi',
    'Sâ',
    'Du',
  ];

  late final AnimationController _growController = AnimationController(
    vsync: this,
    duration: HermesMotion.plantGrow,
  );

  bool _started = false;
  int? _selectedIndex;

  @visibleForTesting
  bool get isAnimating => _growController.isAnimating;

  @visibleForTesting
  double get animationValue => _growController.value;

  @visibleForTesting
  int? get selectedIndex => _selectedIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _growController.value = 1.0;
      _started = true;
    } else if (!_started) {
      _started = true;
      _growController.forward();
    }
  }

  @override
  void dispose() {
    _growController.dispose();
    super.dispose();
  }

  List<_PlantDay> _buildDays() {
    final totals = <DateTime, int>{};
    for (final entry in widget.entries) {
      final day = dayOnly(entry.date);
      totals[day] = (totals[day] ?? 0) + entry.minutes;
    }

    final rawDays = [
      for (var ago = 6; ago >= 0; ago--)
        DateTime(widget.today.year, widget.today.month, widget.today.day - ago),
    ];

    var maxReclaimed = 0;
    final reclaimedPerDay = <int?>[];
    for (final day in rawDays) {
      final screen = totals[day];
      if (screen == null) {
        reclaimedPerDay.add(null);
      } else {
        final reclaimed = widget.baselineMinutes > 0
            ? math.max(0, widget.baselineMinutes - screen)
            : 0;
        reclaimedPerDay.add(reclaimed);
        if (reclaimed > maxReclaimed) maxReclaimed = reclaimed;
      }
    }

    // Keep at least a 1-hour ceiling so tiny wins don't stretch to full height.
    final scaleMax = math.max(maxReclaimed, 60);

    return [
      for (var i = 0; i < rawDays.length; i++)
        _PlantDay(
          date: rawDays[i],
          isToday: i == rawDays.length - 1,
          weekdayLabel: i == rawDays.length - 1
              ? 'Azi'
              : _shortWeekdays[rawDays[i].weekday - 1],
          screenMinutes: totals[rawDays[i]],
          reclaimedMinutes: reclaimedPerDay[i],
          heightRatio: reclaimedPerDay[i] == null
              ? null
              : reclaimedPerDay[i] == 0
                  ? 0.0
                  : (reclaimedPerDay[i]! / scaleMax).clamp(0.16, 1.0),
        ),
    ];
  }

  static String _shortReclaimed(int? minutes) {
    if (minutes == null) return '—';
    if (minutes == 0) return '0m';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  void _toggleDay(int index) {
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final days = _buildDays();
    final hasAnyData = days.any((d) => d.screenMinutes != null);
    final selectedDay =
        _selectedIndex != null && _selectedIndex! < days.length
            ? days[_selectedIndex!]
            : null;

    final todayAccent = isDark ? tokens.accent : tokens.accentStrong;
    final pastLeafColor = Color.lerp(
      tokens.success,
      tokens.sand,
      isDark ? 0.34 : 0.38,
    )!;

    final semanticsSummary = widget.baselineMinutes > 0
        ? 'Grafic cu plante pentru timpul recâștigat în ultimele 7 zile, '
            'față de media de ${prettyMinutes(widget.baselineMinutes)}.'
        : 'Grafic cu plante pentru timpul recâștigat în ultimele 7 zile.';

    return Semantics(
      label: semanticsSummary,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HermesSpace.m,
            HermesSpace.m + 2,
            HermesSpace.m,
            HermesSpace.m,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: HermesSpace.m,
                      runSpacing: HermesSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _legendDot(context, todayAccent, 'Azi'),
                        _legendDot(context, pastLeafColor, 'Zile trecute'),
                      ],
                    ),
                  ),
                  if (widget.baselineMinutes > 0)
                    Text(
                      'Media ${prettyMinutes(widget.baselineMinutes)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.mutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : HermesMotion.press,
                switchInCurve: HermesMotion.easeOut,
                switchOutCurve: HermesMotion.easeOut,
                child: selectedDay == null
                    ? const SizedBox(
                        key: ValueKey('no-tooltip'),
                        height: HermesSpace.s + 2,
                      )
                    : Padding(
                        key: ValueKey('tooltip-${selectedDay.date}'),
                        padding: const EdgeInsets.only(
                          top: HermesSpace.s + 2,
                          bottom: HermesSpace.xs,
                        ),
                        child: _tooltipBanner(context, selectedDay),
                      ),
              ),
              SizedBox(
                height: 168,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _growController,
                          builder: (context, _) => CustomPaint(
                            painter: _PlantGardenPainter(
                              days: days,
                              progress: _growController.value,
                              selectedIndex: _selectedIndex,
                              tokens: tokens,
                              isDark: isDark,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Transparent hit targets aligned 1:1 with the 7 plant columns.
                    Positioned.fill(
                      child: Row(
                        children: [
                          for (var i = 0; i < days.length; i++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: _selectedIndex == i,
                                label: _daySemantics(days[i]),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _toggleDay(i),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: HermesSpace.s),
              Row(
                children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _toggleDay(i),
                        child: _dayFooter(
                          context,
                          day: days[i],
                          selected: _selectedIndex == i,
                          todayAccent: todayAccent,
                        ),
                      ),
                    ),
                ],
              ),
              if (!hasAnyData)
                Padding(
                  padding: const EdgeInsets.only(top: HermesSpace.s + 2),
                  child: Text(
                    'Încă nu sunt date pentru ultimele 7 zile.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.mutedInk,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _daySemantics(_PlantDay day) {
    final prefix = day.isToday ? 'Azi' : day.weekdayLabel;
    if (day.screenMinutes == null) return '$prefix: fără date';
    return '$prefix: screen time ${prettyMinutes(day.screenMinutes!)}, '
        'recâștigat ${prettyMinutes(day.reclaimedMinutes!)}';
  }

  Widget _tooltipBanner(BuildContext context, _PlantDay day) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final title = day.isToday ? 'Azi, până acum' : dateToJson(day.date);
    final details = day.screenMinutes == null
        ? 'Fără date înregistrate'
        : 'Screen time: ${prettyMinutes(day.screenMinutes!)} · '
            'Recâștigat: ${prettyMinutes(day.reclaimedMinutes!)}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpace.s + 4,
        vertical: HermesSpace.s,
      ),
      decoration: BoxDecoration(
        color: tokens.ink,
        borderRadius: BorderRadius.circular(HermesRadius.badge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: theme.textTheme.labelSmall?.copyWith(
              color: tokens.background.withValues(alpha: 0.80),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            details,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens.background,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayFooter(
    BuildContext context, {
    required _PlantDay day,
    required bool selected,
    required Color todayAccent,
  }) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final dayColor = day.isToday || selected ? todayAccent : tokens.ink;
    final valueColor = day.isToday
        ? todayAccent
        : day.reclaimedMinutes == null
            ? tokens.mutedInk.withValues(alpha: 0.6)
            : tokens.mutedInk;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day.weekdayLabel,
            maxLines: 1,
            softWrap: false,
            style: theme.textTheme.labelSmall?.copyWith(
              color: dayColor,
              fontWeight:
                  day.isToday || selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _shortReclaimed(day.reclaimedMinutes),
              maxLines: 1,
              softWrap: false,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: valueColor,
                fontWeight: day.isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label) {
    final tokens = HermesTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tokens.mutedInk,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}

class _PlantDay {
  const _PlantDay({
    required this.date,
    required this.isToday,
    required this.weekdayLabel,
    required this.screenMinutes,
    required this.reclaimedMinutes,
    required this.heightRatio,
  });

  final DateTime date;
  final bool isToday;
  final String weekdayLabel;
  final int? screenMinutes;
  final int? reclaimedMinutes;

  /// `null` = no data (dotted empty pot); `0.0` = tiny bud; `(0..1]` = plant.
  final double? heightRatio;
}

class _PlantGardenPainter extends CustomPainter {
  const _PlantGardenPainter({
    required this.days,
    required this.progress,
    required this.selectedIndex,
    required this.tokens,
    required this.isDark,
  });

  final List<_PlantDay> days;
  final double progress;
  final int? selectedIndex;
  final HermesTokens tokens;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty || size.width <= 0 || size.height <= 0) return;

    final colWidth = size.width / days.length;
    final soilY = size.height - 22;
    final potTopY = soilY - 9;
    final potBottomY = soilY + 9;

    // Subtle organic ground strip anchoring all 7 pots.
    final soilRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(0, soilY - 2, size.width, size.height - 2),
      const Radius.circular(12),
    );
    canvas.drawRRect(
      soilRect,
      Paint()
        ..color = tokens.sand.withValues(alpha: isDark ? 0.10 : 0.28),
    );
    canvas.drawLine(
      Offset(8, soilY),
      Offset(size.width - 8, soilY),
      Paint()
        ..color = tokens.outline.withValues(alpha: isDark ? 0.45 : 0.65)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    final todayAccent = isDark ? tokens.accent : tokens.accentStrong;
    final todayLeaf = tokens.success;
    final todayStem = isDark ? tokens.success : tokens.successInk;
    final pastLeaf = Color.lerp(
      tokens.success,
      tokens.sand,
      isDark ? 0.34 : 0.38,
    )!;
    final pastStem = Color.lerp(
      isDark ? tokens.success : tokens.successInk,
      tokens.sand,
      isDark ? 0.45 : 0.32,
    )!;

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final cx = colWidth * (i + 0.5);
      final isSelected = selectedIndex == i;

      // Soft column highlight for today and for whichever day is tapped.
      if (day.isToday || isSelected) {
        final colRect = RRect.fromRectAndRadius(
          Rect.fromLTRB(
            cx - colWidth * 0.44,
            4,
            cx + colWidth * 0.44,
            size.height - 3,
          ),
          const Radius.circular(16),
        );
        canvas.drawRRect(
          colRect,
          Paint()
            ..color = day.isToday
                ? tokens.accent.withValues(alpha: isDark ? 0.14 : 0.11)
                : tokens.sand.withValues(alpha: isDark ? 0.14 : 0.28),
        );
        if (isSelected) {
          canvas.drawRRect(
            colRect,
            Paint()
              ..color = todayAccent.withValues(alpha: 0.48)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
        }
      }

      // Short stagger across the 7 days inside the single 600 ms controller.
      const staggerStep = 0.055;
      final start = i * staggerStep;
      final span = 1.0 - (days.length - 1) * staggerStep;
      final rawLocal = ((progress - start) / span).clamp(0.0, 1.0);
      final growT = HermesMotion.easeOut.transform(rawLocal);

      final ratio = day.heightRatio;
      if (ratio == null) {
        _drawEmptyDottedPot(
          canvas,
          cx: cx,
          topY: potTopY,
          bottomY: potBottomY,
        );
        continue;
      }

      // Draw plant first so the pot rim sits crisply in front of the stem base.
      final maxStemHeight = (potTopY - 24).clamp(44.0, 116.0);
      final leafColor = day.isToday ? todayLeaf : pastLeaf;
      final stemColor = day.isToday ? todayStem : pastStem;
      final veinColor = day.isToday
          ? tokens.onSuccess.withValues(alpha: isDark ? 0.42 : 0.32)
          : tokens.ink.withValues(alpha: isDark ? 0.24 : 0.18);

      if (growT > 0.001) {
        if (ratio <= 0.0) {
          _drawTinyBud(
            canvas,
            base: Offset(cx, potTopY + 1),
            growT: growT,
            stemColor: stemColor,
            budColor: day.isToday ? todayAccent : leafColor,
          );
        } else {
          _drawPlant(
            canvas,
            base: Offset(cx, potTopY + 1),
            maxHeight: maxStemHeight,
            ratio: ratio,
            growT: growT,
            swaySign: i.isEven ? 1.0 : -1.0,
            isToday: day.isToday,
            stemColor: stemColor,
            leafColor: leafColor,
            veinColor: veinColor,
            crownColor: todayAccent,
          );
        }
      }

      _drawFilledPot(
        canvas,
        cx: cx,
        topY: potTopY,
        bottomY: potBottomY,
        isToday: day.isToday,
        todayAccent: todayAccent,
      );
    }
  }

  void _drawFilledPot(
    Canvas canvas, {
    required double cx,
    required double topY,
    required double bottomY,
    required bool isToday,
    required Color todayAccent,
  }) {
    const topHalf = 11.5;
    const bottomHalf = 8.0;
    const rimHalf = 13.0;
    const rimHeight = 4.6;

    final bodyColor = isToday
        ? tokens.accent.withValues(alpha: isDark ? 0.88 : 0.90)
        : tokens.sand.withValues(alpha: isDark ? 0.46 : 0.85);
    final rimColor = isToday
        ? todayAccent
        : Color.lerp(tokens.sand, tokens.accent, isDark ? 0.30 : 0.35)!;
    final soilFill = tokens.ink.withValues(alpha: isDark ? 0.25 : 0.22);

    // Dark soil rim behind the front lip.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, topY + 1),
        width: topHalf * 1.85,
        height: 4.0,
      ),
      Paint()..color = soilFill,
    );

    // Tapered pot body.
    final body = Path()
      ..moveTo(cx - topHalf, topY + rimHeight - 1)
      ..lineTo(cx + topHalf, topY + rimHeight - 1)
      ..lineTo(cx + bottomHalf, bottomY - 2)
      ..quadraticBezierTo(cx + bottomHalf, bottomY, cx + bottomHalf - 2.5, bottomY)
      ..lineTo(cx - bottomHalf + 2.5, bottomY)
      ..quadraticBezierTo(cx - bottomHalf, bottomY, cx - bottomHalf, bottomY - 2)
      ..close();
    canvas.drawPath(body, Paint()..color = bodyColor);

    // Rounded top rim.
    final rim = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - rimHalf, topY, cx + rimHalf, topY + rimHeight),
      const Radius.circular(3),
    );
    canvas.drawRRect(rim, Paint()..color = rimColor);
  }

  void _drawEmptyDottedPot(
    Canvas canvas, {
    required double cx,
    required double topY,
    required double bottomY,
  }) {
    const topHalf = 11.0;
    const bottomHalf = 7.6;
    const rimHalf = 12.5;
    const rimHeight = 4.5;

    final strokePaint = Paint()
      ..color = tokens.mutedInk.withValues(alpha: isDark ? 0.55 : 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    final potBody = Path()
      ..moveTo(cx - topHalf, topY + rimHeight)
      ..lineTo(cx - bottomHalf, bottomY - 1.5)
      ..quadraticBezierTo(cx, bottomY + 1.0, cx + bottomHalf, bottomY - 1.5)
      ..lineTo(cx + topHalf, topY + rimHeight);
    _drawDashedPath(canvas, potBody, strokePaint, dash: 3.2, gap: 2.8);

    final rim = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(cx - rimHalf, topY, cx + rimHalf, topY + rimHeight),
          const Radius.circular(2.5),
        ),
      );
    _drawDashedPath(canvas, rim, strokePaint, dash: 3.0, gap: 2.6);
  }

  void _drawTinyBud(
    Canvas canvas, {
    required Offset base,
    required double growT,
    required Color stemColor,
    required Color budColor,
  }) {
    final stemHeight = 14.0 * growT;
    final tip = Offset(base.dx + 1.2 * growT, base.dy - stemHeight);

    final stem = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        base.dx - 1.5,
        base.dy - stemHeight * 0.5,
        tip.dx,
        tip.dy,
      );
    canvas.drawPath(
      stem,
      Paint()
        ..color = stemColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    final budT = ((growT - 0.15) / 0.85).clamp(0.0, 1.0);
    if (budT <= 0) return;
    final scale = 0.35 + 0.65 * budT;

    // Two tiny emerging cotyledons hugging the small bud.
    _drawBotanicalLeaf(
      canvas,
      origin: Offset(tip.dx, tip.dy + 2),
      length: 7.5 * scale,
      width: 4.0 * scale,
      angle: -math.pi * 0.72,
      fillColor: budColor.withValues(alpha: budT),
      veinColor: Colors.transparent,
    );
    _drawBotanicalLeaf(
      canvas,
      origin: Offset(tip.dx, tip.dy + 2),
      length: 7.5 * scale,
      width: 4.0 * scale,
      angle: -math.pi * 0.28,
      fillColor: budColor.withValues(alpha: budT),
      veinColor: Colors.transparent,
    );
    canvas.drawCircle(
      Offset(tip.dx, tip.dy - 1.2 * scale),
      2.4 * scale,
      Paint()..color = budColor.withValues(alpha: budT),
    );
  }

  void _drawPlant(
    Canvas canvas, {
    required Offset base,
    required double maxHeight,
    required double ratio,
    required double growT,
    required double swaySign,
    required bool isToday,
    required Color stemColor,
    required Color leafColor,
    required Color veinColor,
    required Color crownColor,
  }) {
    final fullHeight = 26.0 + (maxHeight - 26.0) * ratio;
    final p0 = base;
    final p1 = Offset(
      base.dx + swaySign * 5.0 * ratio,
      base.dy - fullHeight * 0.36,
    );
    final p2 = Offset(
      base.dx - swaySign * 4.0 * ratio,
      base.dy - fullHeight * 0.72,
    );
    final p3 = Offset(
      base.dx + swaySign * 1.5 * ratio,
      base.dy - fullHeight,
    );

    final fullStem = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);
    final metric = fullStem.computeMetrics().first;
    final partialStem = metric.extractPath(0, metric.length * growT);

    canvas.drawPath(
      partialStem,
      Paint()
        ..color = stemColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isToday ? 2.6 : 2.1
        ..strokeCap = StrokeCap.round,
    );

    // Determine leaf pairs along the stem based on reclaimed height.
    final pairPositions = ratio < 0.32
        ? const [0.58]
        : ratio < 0.62
            ? const [0.40, 0.72]
            : const [0.30, 0.56, 0.80];

    for (var idx = 0; idx < pairPositions.length; idx++) {
      final pos = pairPositions[idx];
      if (growT <= pos * 0.85) continue;
      final leafT =
          ((growT - pos * 0.85) / (1.0 - pos * 0.85)).clamp(0.0, 1.0);
      final scale = 0.32 + 0.68 * HermesMotion.easeOut.transform(leafT);
      final tangent = metric.getTangentForOffset(metric.length * pos);
      if (tangent == null) continue;

      // Lower leaves are fuller; upper leaves are slightly more slender.
      final sizeBoost = 1.0 - idx * 0.14;
      final leafLen = (isToday ? 16.5 : 14.0) * sizeBoost * (0.78 + 0.22 * ratio);
      final leafWid = (isToday ? 8.6 : 7.4) * sizeBoost * (0.80 + 0.20 * ratio);
      final spread = 0.16 * (1.0 - leafT);

      _drawBotanicalLeaf(
        canvas,
        origin: tangent.position,
        length: leafLen * scale,
        width: leafWid * scale,
        angle: -math.pi * 0.76 - spread,
        fillColor: leafColor.withValues(alpha: leafT),
        veinColor: veinColor.withValues(alpha: leafT),
      );
      _drawBotanicalLeaf(
        canvas,
        origin: tangent.position,
        length: leafLen * scale,
        width: leafWid * scale,
        angle: -math.pi * 0.24 + spread,
        fillColor: leafColor.withValues(alpha: leafT),
        veinColor: veinColor.withValues(alpha: leafT),
      );
    }

    // Crown shoot / blossom at the tip once the stem finishes rising.
    if (growT > 0.72) {
      final tipT = ((growT - 0.72) / 0.28).clamp(0.0, 1.0);
      final tipScale = 0.35 + 0.65 * HermesMotion.easeOut.transform(tipT);
      final tip = metric.getTangentForOffset(metric.length * growT)?.position ??
          p3;

      _drawBotanicalLeaf(
        canvas,
        origin: tip,
        length: (isToday ? 13.5 : 11.0) * tipScale,
        width: (isToday ? 7.2 : 5.8) * tipScale,
        angle: -math.pi * 0.5 + swaySign * 0.08,
        fillColor: (isToday ? crownColor : leafColor).withValues(alpha: tipT),
        veinColor: veinColor.withValues(alpha: tipT),
      );

      // Warm caramel highlight blossom dot on today's thriving plant.
      if (isToday && ratio >= 0.45) {
        canvas.drawCircle(
          Offset(tip.dx + swaySign * 1.0, tip.dy - 2.0),
          2.6 * tipScale,
          Paint()..color = tokens.surface.withValues(alpha: 0.75 * tipT),
        );
      }
    }
  }

  void _drawBotanicalLeaf(
    Canvas canvas, {
    required Offset origin,
    required double length,
    required double width,
    required double angle,
    required Color fillColor,
    required Color veinColor,
  }) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);

    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        length * 0.28,
        -width * 0.78,
        length * 0.76,
        -width * 0.64,
        length,
        0,
      )
      ..cubicTo(
        length * 0.76,
        width * 0.64,
        length * 0.28,
        width * 0.78,
        0,
        0,
      )
      ..close();
    canvas.drawPath(leaf, Paint()..color = fillColor);

    if (veinColor.a > 0) {
      canvas.drawLine(
        Offset(length * 0.14, 0),
        Offset(length * 0.74, 0),
        Paint()
          ..color = veinColor
          ..strokeWidth = 0.9
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_PlantGardenPainter old) =>
      old.progress != progress ||
      old.selectedIndex != selectedIndex ||
      old.isDark != isDark ||
      old.tokens != tokens ||
      old.days.length != days.length ||
      _daysChanged(old.days, days);

  static bool _daysChanged(List<_PlantDay> a, List<_PlantDay> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].reclaimedMinutes != b[i].reclaimedMinutes ||
          a[i].screenMinutes != b[i].screenMinutes ||
          a[i].date != b[i].date) {
        return true;
      }
    }
    return false;
  }
}
