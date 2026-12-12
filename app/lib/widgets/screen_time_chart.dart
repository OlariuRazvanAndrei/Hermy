import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import '../services/api_service.dart' show prettyMinutes;
import '../theme.dart';

/// 7-day botanical garden chart showing reclaimed time per day
/// (`baseline - screen`, minimum 0) as plants growing inside cylindrical glass
/// bell jars (cloches) resting directly on the warm background shelf, drawn
/// entirely in code with [CustomPainter].
///
/// Every jar represents the user's full baseline average (first 6 days), so
/// each plant visually reveals what fraction of the jar was reclaimed:
/// - 0 reclaimed minutes -> a tiny emerging bud at the base.
/// - More reclaimed time -> a taller curved stem with leaves + a delicate
///   dotted level mark on the glass at the plant's tip.
/// - Days without recorded screen time -> an empty glass jar on a dotted base.
/// - Today ("Azi") -> slightly larger cloche (~9% wider/taller), thicker
///   caramel contour, soft warm halo behind the glass, caramel pill label with
///   cream text, while the 6 past jars stay gently muted.
///
/// Plays a single staggered entrance (~600 ms, left-to-right, ease-out) where
/// each glass cloche rises from the shelf together with its plant, and renders
/// immediately at full height under `MediaQuery.disableAnimations`.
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

  static const double _staggerStep = 0.055;

  /// Eased `[0..1]` rise progress for jar [index] (left-to-right, Today last)
  /// from the single 600 ms controller value [progress].
  @visibleForTesting
  static double jarProgressAt(int index, double progress, {int count = 7}) {
    final start = index * _staggerStep;
    final span = 1.0 - (count - 1) * _staggerStep;
    final raw = ((progress - start) / span).clamp(0.0, 1.0);
    return HermesMotion.easeOut.transform(raw);
  }

  static double _jarRawLocal(int index, double progress, {int count = 7}) {
    final start = index * _staggerStep;
    final span = 1.0 - (count - 1) * _staggerStep;
    return ((progress - start) / span).clamp(0.0, 1.0);
  }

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

  @visibleForTesting
  List<double?> get dayRatios =>
      _buildDays().map((day) => day.heightRatio).toList();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _growController.value = 1.0;
      _started = true;
    } else if (!_started && TickerMode.valuesOf(context).enabled) {
      // Wait until the tab is actually visible (IndexedStack keeps offstage
      // tabs muted) so the user sees the jars and plants rise together once.
      _started = true;
      _growController.forward();
    }
  }

  @override
  void dispose() {
    _growController.dispose();
    super.dispose();
  }

  List<_JarDay> _buildDays() {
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

    // Y axis: whole hours, from 0 to the best day rounded up (at least 1h).
    // Every jar is as tall as its own plant, so the jars read as bars.
    final jarCeiling = axisMaxMinutesFor(maxReclaimed);

    return [
      for (var i = 0; i < rawDays.length; i++)
        _JarDay(
          date: rawDays[i],
          isToday: i == rawDays.length - 1,
          weekdayLabel: i == rawDays.length - 1
              ? 'Azi'
              : _shortWeekdays[rawDays[i].weekday - 1],
          screenMinutes: totals[rawDays[i]],
          reclaimedMinutes: reclaimedPerDay[i],
          heightRatio: reclaimedPerDay[i] == null
              ? null
              : (reclaimedPerDay[i]! / jarCeiling).clamp(0.0, 1.0),
        ),
    ];
  }

  /// Top of the Y axis in minutes: the best day rounded up to a whole hour.
  @visibleForTesting
  static int axisMaxMinutesFor(int maxReclaimedMinutes) =>
      math.max(1, (maxReclaimedMinutes / 60).ceil()) * 60;

  static const double _axisWidth = 34.0;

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
        ? 'Grafic cu borcane de sticlă pentru timpul recâștigat în ultimele '
            '7 zile. Fiecare borcan e cât timpul recâștigat în ziua aceea; '
            'media ta e ${prettyMinutes(widget.baselineMinutes)}.'
        : 'Grafic cu borcane de sticlă pentru timpul recâștigat în ultimele '
            '7 zile.';

    return Semantics(
      label: semanticsSummary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: HermesSpace.m,
            runSpacing: HermesSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _legendDot(context, todayAccent, 'Azi'),
              _legendDot(context, pastLeafColor, 'Zile trecute'),
            ],
          ),
          const SizedBox(height: HermesSpace.s + 2),
          SizedBox(
            height: 220,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _GlassJarGardenPainter(
                        days: days,
                        progressListenable: _growController,
                        selectedIndex: _selectedIndex,
                        tokens: tokens,
                        isDark: isDark,
                        axisMaxMinutes: _axisMax(days),
                        axisWidth: _axisWidth,
                        axisLabelStyle: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          color: tokens.mutedInk,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
                // Transparent hit targets aligned 1:1 with the 7 glass jars.
                Positioned.fill(
                  left: _axisWidth,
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
          Padding(
            padding: const EdgeInsets.only(left: _axisWidth),
            child: Row(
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
          ),
          // Plain text under the chart, no box: what the jars mean, or the
          // details of the jar the user tapped.
          Padding(
            padding: const EdgeInsets.only(top: HermesSpace.s + 4),
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : HermesMotion.press,
              child: Text(
                selectedDay == null
                    ? 'Înălțimea borcanului = timpul recâștigat în ziua aceea'
                    : _detailText(selectedDay),
                key: ValueKey(selectedDay?.date),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: selectedDay == null ? tokens.mutedInk : tokens.ink,
                  fontWeight:
                      selectedDay == null ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ),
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
    );
  }

  int _axisMax(List<_JarDay> days) => axisMaxMinutesFor(
        days.fold<int>(0, (m, d) => math.max(m, d.reclaimedMinutes ?? 0)),
      );

  String _detailText(_JarDay day) {
    final title = day.isToday ? 'Azi' : dateToJson(day.date);
    final details = day.screenMinutes == null
        ? 'Fără date înregistrate'
        : 'Screen time: ${prettyMinutes(day.screenMinutes!)} · '
            'Recâștigat: ${prettyMinutes(day.reclaimedMinutes!)}';
    return '$title  ·  $details';
  }

  String _daySemantics(_JarDay day) {
    final prefix = day.isToday ? 'Azi' : day.weekdayLabel;
    if (day.screenMinutes == null) return '$prefix: fără date';
    return '$prefix: screen time ${prettyMinutes(day.screenMinutes!)}, '
        'recâștigat ${prettyMinutes(day.reclaimedMinutes!)}';
  }

  Widget _dayFooter(
    BuildContext context, {
    required _JarDay day,
    required bool selected,
    required Color todayAccent,
  }) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dayColor = day.isToday
        ? tokens.onAccent
        : selected
            ? todayAccent
            : tokens.mutedInk;
    final valueColor = day.isToday
        ? todayAccent
        : day.reclaimedMinutes == null
            ? tokens.mutedInk.withValues(alpha: 0.55)
            : tokens.mutedInk.withValues(alpha: isDark ? 0.80 : 0.84);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Keep every weekday label inside an identical pill box height so all
          // 7 labels and values align on the same horizontal baselines.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: day.isToday
                ? BoxDecoration(
                    color: tokens.accentStrong,
                    borderRadius: BorderRadius.circular(999),
                  )
                : selected
                    ? BoxDecoration(
                        color: tokens.sand.withValues(
                          alpha: isDark ? 0.22 : 0.45,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      )
                    : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                day.weekdayLabel,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: dayColor,
                  fontWeight:
                      day.isToday || selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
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

class _JarDay {
  const _JarDay({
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

  /// `null` = no data (empty jar with dotted base); `0.0` = tiny bud; `(0..1]` = fraction of baseline.
  final double? heightRatio;
}

class _GlassJarGardenPainter extends CustomPainter {
  _GlassJarGardenPainter({
    required this.days,
    required this.progressListenable,
    required this.selectedIndex,
    required this.tokens,
    required this.isDark,
    required this.axisMaxMinutes,
    required this.axisWidth,
    required this.axisLabelStyle,
  }) : super(repaint: progressListenable);

  final int axisMaxMinutes;
  final double axisWidth;
  final TextStyle? axisLabelStyle;

  final List<_JarDay> days;
  final Animation<double> progressListenable;
  final int? selectedIndex;
  final HermesTokens tokens;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty || size.width <= 0 || size.height <= 0) return;

    final progress = progressListenable.value;
    final plotLeft = axisWidth;
    final colWidth = (size.width - plotLeft) / days.length;
    final pastJarWidth = (colWidth * 0.68).clamp(22.0, 38.0);
    final todayJarWidth = (pastJarWidth * 1.10).clamp(24.0, 43.0);

    final baseTopY = size.height - 20.0;
    final baseBottomY = size.height - 7.0;
    final plantBaseY = baseTopY - 1.5;
    const plotTopY = 30.0; // room for the tallest jar's dome above its plant
    double yFor(int minutes) =>
        plantBaseY - (minutes / axisMaxMinutes) * (plantBaseY - plotTopY);

    _drawAxis(canvas, size: size, plotLeft: plotLeft, yFor: yFor);

    // Warm, tapered shelf resting directly on the Crem / dark Petrol background
    // so the 7 glass cloches feel grounded without a card box around them.
    _drawShelf(canvas, size: size, baseBottomY: baseBottomY);

    final todayAccent = isDark ? tokens.accent : tokens.accentStrong;
    final todayLeaf = tokens.success;
    final todayStem = isDark ? tokens.success : tokens.successInk;
    final pastLeaf = Color.lerp(
      tokens.success,
      tokens.sand,
      isDark ? 0.38 : 0.40,
    )!
        .withValues(alpha: isDark ? 0.80 : 0.82);
    final pastStem = Color.lerp(
      isDark ? tokens.success : tokens.successInk,
      tokens.sand,
      isDark ? 0.48 : 0.36,
    )!
        .withValues(alpha: isDark ? 0.82 : 0.84);

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final cx = plotLeft + colWidth * (i + 0.5);
      final isSelected = selectedIndex == i;
      final isEmpty = day.heightRatio == null;

      final jarWidth = day.isToday ? todayJarWidth : pastJarWidth;
      final halfW = jarWidth / 2;
      final domeRadius = halfW;
      // The jar wraps its plant: plant tip at the day's value on the Y axis,
      // dome just above it. Empty days and 0-reclaimed days get a short jar.
      final tipY = yFor(day.reclaimedMinutes ?? 0);
      final minJarTop = baseTopY - (domeRadius * 2 + 14.0);
      final fullJarTop = math.min(tipY - domeRadius * 0.85 - 4.0, minJarTop);
      final fullJarHeight = baseTopY - fullJarTop;
      final interiorHeight = plantBaseY - yFor(axisMaxMinutes);

      // Coordinated staggered entrance: glass cloche, pedestal, halo, and plant
      // all rise together left-to-right (Today last) from the shelf upward.
      final rawLocal = ScreenTimeWeekChartState._jarRawLocal(
        i,
        progress,
        count: days.length,
      );
      final growT = ScreenTimeWeekChartState.jarProgressAt(
        i,
        progress,
        count: days.length,
      );
      if (growT <= 0.001) continue;

      final baseT = HermesMotion.easeOut.transform(
        (rawLocal / 0.28).clamp(0.0, 1.0),
      );
      final glassAlpha = (rawLocal / 0.18).clamp(0.0, 1.0);
      final currentJarHeight = fullJarHeight * growT;
      final currentJarTop = baseTopY - currentJarHeight;
      final currentDomeRadius = math.min(domeRadius, currentJarHeight);

      // Soft warm caramel halo behind Today's jar so it draws the eye calmly
      // without feeling loud or boxy.
      if (day.isToday) {
        _drawTodayHalo(
          canvas,
          cx: cx,
          halfW: halfW,
          jarTop: currentJarTop,
          baseBottomY: baseBottomY,
          opacity: growT,
        );
      }

      // Subtle selection ring only when the user taps a jar to inspect it.
      if (isSelected && growT > 0.35) {
        final selOpacity = ((growT - 0.35) / 0.65).clamp(0.0, 1.0);
        final glowRect = RRect.fromRectAndRadius(
          Rect.fromLTRB(
            cx - halfW - 4.0,
            currentJarTop - 5.5,
            cx + halfW + 4.0,
            baseBottomY + 2.5,
          ),
          Radius.circular(domeRadius + 5),
        );
        canvas.drawRRect(
          glowRect,
          Paint()
            ..color = tokens.sand.withValues(
              alpha: (isDark ? 0.14 : 0.24) * selOpacity,
            ),
        );
        canvas.drawRRect(
          glowRect,
          Paint()
            ..color = todayAccent.withValues(alpha: 0.62 * selOpacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      final glassPath = _buildClochePath(
        cx: cx,
        halfW: halfW,
        jarHeight: currentJarHeight,
        domeRadius: domeRadius,
        baseTopY: baseTopY,
      );

      // Layer 1: Translucent cylindrical glass interior tint (behind plant).
      _drawGlassInterior(
        canvas,
        glassPath: glassPath,
        cx: cx,
        halfW: halfW,
        jarTop: currentJarTop,
        baseTopY: baseTopY,
        isToday: day.isToday,
        isEmpty: isEmpty,
        opacity: glassAlpha,
      );

      // Layer 2: Clipped interior soil mound, plant, and dotted level mark.
      final ratio = day.heightRatio;
      if (ratio != null) {
        canvas.save();
        canvas.clipPath(glassPath);

        // Tiny moss/soil mound seated on the wooden base inside the glass.
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, baseTopY + 1.0),
            width: jarWidth * 0.72 * (0.85 + 0.15 * baseT),
            height: 6.5,
          ),
          Paint()
            ..color = Color.lerp(
              tokens.ink,
              tokens.successInk,
              0.45,
            )!
                .withValues(
                  alpha: (isDark
                          ? (day.isToday ? 0.42 : 0.28)
                          : (day.isToday ? 0.26 : 0.16)) *
                      baseT,
                ),
        );

        final leafColor = day.isToday ? todayLeaf : pastLeaf;
        final stemColor = day.isToday ? todayStem : pastStem;
        final veinColor = day.isToday
            ? tokens.onSuccess.withValues(alpha: isDark ? 0.44 : 0.34)
            : tokens.ink.withValues(alpha: isDark ? 0.18 : 0.14);

        if (ratio <= 0.0) {
          _drawTinyBud(
            canvas,
            base: Offset(cx, plantBaseY),
            growT: growT,
            stemColor: stemColor,
            budColor: day.isToday ? todayAccent : leafColor,
          );
        } else {
          final targetHeight = math.max(interiorHeight * ratio, 12.0);
          final currentTipY = plantBaseY - targetHeight * growT;

          // Delicate dotted level line + glass rim ticks aligned to plant tip.
          if (growT > 0.08) {
            _drawLevelMark(
              canvas,
              cx: cx,
              halfW: halfW,
              levelY: currentTipY,
              opacity: ((growT - 0.08) / 0.28).clamp(0.0, 1.0),
              isToday: day.isToday,
              todayAccent: todayAccent,
            );
          }

          _drawPlant(
            canvas,
            base: Offset(cx, plantBaseY),
            targetHeight: targetHeight,
            maxHalfSpan: halfW - 3.2,
            growT: growT,
            swaySign: i.isEven ? 1.0 : -1.0,
            isToday: day.isToday,
            stemColor: stemColor,
            leafColor: leafColor,
            veinColor: veinColor,
            crownColor: todayAccent,
          );
        }
        canvas.restore();
      }

      // Layer 3: Front glass specular reflections, dome finial, and contour.
      _drawGlassFront(
        canvas,
        glassPath: glassPath,
        cx: cx,
        halfW: halfW,
        jarTop: currentJarTop,
        jarHeight: currentJarHeight,
        domeRadius: currentDomeRadius,
        fullDomeRadius: domeRadius,
        baseTopY: baseTopY,
        growT: growT,
        opacity: glassAlpha,
        isToday: day.isToday,
        isEmpty: isEmpty,
        todayAccent: todayAccent,
      );

      // Layer 4: Wooden / Caramel pedestal base (or dotted base when no data).
      if (isEmpty) {
        _drawEmptyDottedBase(
          canvas,
          cx: cx,
          halfW: halfW * (0.90 + 0.10 * baseT),
          topY: baseTopY,
          bottomY: baseBottomY,
          opacity: baseT,
        );
      } else {
        _drawWoodenBase(
          canvas,
          cx: cx,
          halfW: halfW * (0.90 + 0.10 * baseT),
          topY: baseTopY,
          bottomY: baseBottomY,
          isToday: day.isToday,
          todayAccent: todayAccent,
          opacity: baseT,
        );
      }
    }
  }

  /// Y axis on the left: hour labels and faint dashed grid lines behind the
  /// jars, so the jars read as a chart with a scale.
  void _drawAxis(
    Canvas canvas, {
    required Size size,
    required double plotLeft,
    required double Function(int minutes) yFor,
  }) {
    final hours = axisMaxMinutes ~/ 60;
    final gridPaint = Paint()
      ..color = tokens.mutedInk.withValues(alpha: isDark ? 0.22 : 0.20)
      ..strokeWidth = 1.0;
    for (var h = 0; h <= hours; h++) {
      final y = yFor(h * 60);
      // Dashed grid line across the plot.
      var x = plotLeft;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 4, size.width), y),
          gridPaint,
        );
        x += 8;
      }
      final label = TextPainter(
        text: TextSpan(text: h == 0 ? '0' : '${h}h', style: axisLabelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(plotLeft - 8 - label.width, y - label.height / 2),
      );
    }
    // Solid Y axis line.
    canvas.drawLine(
      Offset(plotLeft - 2, yFor(axisMaxMinutes) - 6),
      Offset(plotLeft - 2, yFor(0)),
      Paint()
        ..color = tokens.mutedInk.withValues(alpha: isDark ? 0.40 : 0.36)
        ..strokeWidth = 1.2,
    );
  }

  void _drawShelf(
    Canvas canvas, {
    required Size size,
    required double baseBottomY,
  }) {
    // Soft tapered warm shelf surface beneath the pedestals (no hard box).
    final shelfRect = Rect.fromLTRB(0, baseBottomY - 2.5, size.width, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shelfRect, const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(
          stops: const [0.0, 0.08, 0.92, 1.0],
          colors: [
            tokens.sand.withValues(alpha: 0.0),
            tokens.sand.withValues(alpha: isDark ? 0.12 : 0.34),
            tokens.sand.withValues(alpha: isDark ? 0.12 : 0.34),
            tokens.sand.withValues(alpha: 0.0),
          ],
        ).createShader(shelfRect),
    );

    // Subtle tapered shelf edge line right where the wooden bases rest.
    final lineRect = Rect.fromLTRB(0, baseBottomY - 0.5, size.width, baseBottomY + 1.0);
    canvas.drawLine(
      Offset(2, baseBottomY + 0.2),
      Offset(size.width - 2, baseBottomY + 0.2),
      Paint()
        ..shader = LinearGradient(
          stops: const [0.0, 0.08, 0.92, 1.0],
          colors: [
            tokens.outline.withValues(alpha: 0.0),
            (isDark ? tokens.sand : tokens.accent).withValues(
              alpha: isDark ? 0.32 : 0.36,
            ),
            (isDark ? tokens.sand : tokens.accent).withValues(
              alpha: isDark ? 0.32 : 0.36,
            ),
            tokens.outline.withValues(alpha: 0.0),
          ],
        ).createShader(lineRect)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawTodayHalo(
    Canvas canvas, {
    required double cx,
    required double halfW,
    required double jarTop,
    required double baseBottomY,
    required double opacity,
  }) {
    final haloRect = Rect.fromLTRB(
      cx - halfW - 7.0,
      jarTop - 9.0,
      cx + halfW + 7.0,
      baseBottomY + 3.0,
    );
    if (haloRect.height <= 4) return;

    canvas.drawOval(
      haloRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.08),
          radius: 0.54,
          stops: const [0.0, 0.52, 1.0],
          colors: [
            tokens.accent.withValues(alpha: (isDark ? 0.28 : 0.24) * opacity),
            tokens.accent.withValues(alpha: (isDark ? 0.11 : 0.09) * opacity),
            tokens.accent.withValues(alpha: 0.0),
          ],
        ).createShader(haloRect),
    );
  }

  Path _buildClochePath({
    required double cx,
    required double halfW,
    required double jarHeight,
    required double domeRadius,
    required double baseTopY,
  }) {
    // While the jar height is still below its semicircular dome radius, inflate
    // an elliptical dome smoothly out of the base; once taller, keep a true
    // semicircular dome atop straight cylindrical walls.
    if (jarHeight <= domeRadius + 0.5) {
      final domeRect = Rect.fromLTWH(
        cx - halfW,
        baseTopY - jarHeight,
        halfW * 2,
        jarHeight * 2,
      );
      return Path()
        ..moveTo(cx - halfW, baseTopY)
        ..arcTo(domeRect, math.pi, math.pi, false)
        ..close();
    }

    final jarTop = baseTopY - jarHeight;
    final domeRect = Rect.fromLTWH(
      cx - halfW,
      jarTop,
      halfW * 2,
      domeRadius * 2,
    );
    return Path()
      ..moveTo(cx - halfW, baseTopY)
      ..lineTo(cx - halfW, jarTop + domeRadius)
      ..arcTo(domeRect, math.pi, math.pi, false)
      ..lineTo(cx + halfW, baseTopY)
      ..close();
  }

  void _drawGlassInterior(
    Canvas canvas, {
    required Path glassPath,
    required double cx,
    required double halfW,
    required double jarTop,
    required double baseTopY,
    required bool isToday,
    required bool isEmpty,
    required double opacity,
  }) {
    final bounds = Rect.fromLTRB(cx - halfW, jarTop, cx + halfW, baseTopY);
    if (bounds.height <= 0.5) return;

    final sheen = isDark ? tokens.ink : tokens.surface;
    final List<Color> gradientColors;
    if (isDark) {
      if (isEmpty) {
        gradientColors = [
          sheen.withValues(alpha: 0.07 * opacity),
          sheen.withValues(alpha: 0.025 * opacity),
          sheen.withValues(alpha: 0.025 * opacity),
          sheen.withValues(alpha: 0.06 * opacity),
        ];
      } else if (isToday) {
        gradientColors = [
          sheen.withValues(alpha: 0.25 * opacity),
          sheen.withValues(alpha: 0.13 * opacity),
          sheen.withValues(alpha: 0.07 * opacity),
          tokens.accent.withValues(alpha: 0.24 * opacity),
        ];
      } else {
        gradientColors = [
          sheen.withValues(alpha: 0.12 * opacity),
          sheen.withValues(alpha: 0.05 * opacity),
          sheen.withValues(alpha: 0.03 * opacity),
          sheen.withValues(alpha: 0.095 * opacity),
        ];
      }
    } else {
      if (isEmpty) {
        gradientColors = [
          tokens.ink.withValues(alpha: 0.035 * opacity),
          sheen.withValues(alpha: 0.28 * opacity),
          sheen.withValues(alpha: 0.10 * opacity),
          tokens.ink.withValues(alpha: 0.035 * opacity),
        ];
      } else if (isToday) {
        gradientColors = [
          tokens.accent.withValues(alpha: 0.16 * opacity),
          sheen.withValues(alpha: 0.88 * opacity),
          sheen.withValues(alpha: 0.56 * opacity),
          tokens.accent.withValues(alpha: 0.14 * opacity),
        ];
      } else {
        gradientColors = [
          tokens.ink.withValues(alpha: 0.075 * opacity),
          sheen.withValues(alpha: 0.44 * opacity),
          sheen.withValues(alpha: 0.18 * opacity),
          tokens.ink.withValues(alpha: 0.065 * opacity),
        ];
      }
    }

    canvas.drawPath(
      glassPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0.0, 0.28, 0.72, 1.0],
          colors: gradientColors,
        ).createShader(bounds),
    );
  }

  void _drawGlassFront(
    Canvas canvas, {
    required Path glassPath,
    required double cx,
    required double halfW,
    required double jarTop,
    required double jarHeight,
    required double domeRadius,
    required double fullDomeRadius,
    required double baseTopY,
    required double growT,
    required double opacity,
    required bool isToday,
    required bool isEmpty,
    required Color todayAccent,
  }) {
    final jarWidth = halfW * 2;
    final sheen = isDark ? tokens.ink : tokens.surface;

    // Subtle vertical specular reflection on the left curve of the cylinder.
    final highlightAlpha = (isEmpty
            ? (isDark ? 0.12 : 0.34)
            : isToday
                ? (isDark ? 0.40 : 0.94)
                : (isDark ? 0.18 : 0.56)) *
        opacity;
    final highlightX = cx - halfW + jarWidth * 0.21;
    final cylinderTop = jarTop + fullDomeRadius + 2.5;
    final cylinderBottom = baseTopY - 7.5;
    if (cylinderBottom > cylinderTop + 3.0) {
      canvas.drawLine(
        Offset(highlightX, cylinderTop),
        Offset(highlightX, cylinderBottom),
        Paint()
          ..color = sheen.withValues(alpha: highlightAlpha)
          ..strokeWidth = (jarWidth * 0.075).clamp(1.8, 3.0)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Curved specular glint kissing the upper-left glass dome.
    if (domeRadius > 6.0) {
      final insetX = jarWidth * 0.16;
      final insetY = math.min(jarWidth * 0.15, domeRadius * 0.35);
      final domeHighlightRect = Rect.fromLTWH(
        cx - halfW + insetX,
        jarTop + insetY,
        jarWidth - insetX * 2,
        math.max(2.0, domeRadius * 2 - insetY * 2),
      );
      canvas.drawArc(
        domeHighlightRect,
        -math.pi * 0.84,
        math.pi * 0.26,
        false,
        Paint()
          ..color = sheen.withValues(alpha: highlightAlpha * 0.88)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (jarWidth * 0.055).clamp(1.4, 2.2)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Whisper-thin right rim highlight for cylindrical depth.
    final rightTop = jarTop + fullDomeRadius + 6.0;
    final rightBottom = baseTopY - 9.0;
    if (rightBottom > rightTop + 3.0) {
      canvas.drawLine(
        Offset(cx + halfW - 3.0, rightTop),
        Offset(cx + halfW - 3.0, rightBottom),
        Paint()
          ..color = sheen.withValues(alpha: highlightAlpha * 0.34)
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Glass contour: thicker warm Caramel on Today, delicate muted contour on
    // the 6 past jars so both light (Crem) and dark (Petrol) stay legible.
    final strokeColor = isEmpty
        ? tokens.mutedInk.withValues(alpha: (isDark ? 0.34 : 0.26) * opacity)
        : isToday
            ? todayAccent.withValues(alpha: (isDark ? 0.90 : 0.88) * opacity)
            : tokens.ink.withValues(alpha: (isDark ? 0.28 : 0.21) * opacity);
    final outlinePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isToday ? 2.1 : 1.05;
    canvas.drawPath(glassPath, outlinePaint);

    // Delicate rounded glass knob/finial perched atop the rising dome.
    final knobT = ((growT - 0.12) / 0.30).clamp(0.0, 1.0);
    if (knobT > 0.01 && jarHeight > 6.0) {
      final knobRect = Rect.fromCenter(
        center: Offset(cx, jarTop - 1.8),
        width: (jarWidth * 0.20).clamp(5.2, 8.0) * (0.65 + 0.35 * knobT),
        height: 4.0 * (0.65 + 0.35 * knobT),
      );
      canvas.drawOval(
        knobRect,
        Paint()
          ..color = sheen.withValues(
            alpha: (isDark
                    ? (isToday ? 0.28 : 0.13)
                    : (isToday ? 0.78 : 0.44)) *
                knobT,
          ),
      );
      canvas.drawOval(
        knobRect,
        Paint()
          ..color = strokeColor.withValues(alpha: strokeColor.a * 0.90 * knobT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isToday ? 1.35 : 0.95,
      );
    }
  }

  void _drawLevelMark(
    Canvas canvas, {
    required double cx,
    required double halfW,
    required double levelY,
    required double opacity,
    required bool isToday,
    required Color todayAccent,
  }) {
    final markColor = isToday
        ? todayAccent.withValues(alpha: (isDark ? 0.68 : 0.56) * opacity)
        : tokens.mutedInk.withValues(alpha: (isDark ? 0.50 : 0.42) * opacity);

    final dashLine = Path()
      ..moveTo(cx - halfW + 4.5, levelY)
      ..lineTo(cx + halfW - 4.5, levelY);
    _drawDashedPath(
      canvas,
      dashLine,
      Paint()
        ..color = markColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
      dash: 2.0,
      gap: 2.6,
    );

    // Tiny calibration ticks etched onto the inner glass walls at tip height.
    final tickPaint = Paint()
      ..color = markColor.withValues(alpha: (markColor.a * 1.35).clamp(0.0, 1.0))
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - halfW + 1.0, levelY),
      Offset(cx - halfW + 4.0, levelY),
      tickPaint,
    );
    canvas.drawLine(
      Offset(cx + halfW - 4.0, levelY),
      Offset(cx + halfW - 1.0, levelY),
      tickPaint,
    );
  }

  void _drawWoodenBase(
    Canvas canvas, {
    required double cx,
    required double halfW,
    required double topY,
    required double bottomY,
    required bool isToday,
    required Color todayAccent,
    required double opacity,
  }) {
    final collarHalf = halfW + 1.4;
    final plinthHalf = halfW + 3.0;
    final collarBottom = topY + 3.8;
    final sheen = isDark ? tokens.ink : tokens.surface;

    final bodyColor = isToday
        ? tokens.accent.withValues(alpha: (isDark ? 0.96 : 0.98) * opacity)
        : Color.lerp(tokens.sand, tokens.accent, isDark ? 0.24 : 0.20)!
            .withValues(alpha: (isDark ? 0.50 : 0.78) * opacity);
    final collarColor = isToday
        ? todayAccent.withValues(alpha: opacity)
        : Color.lerp(tokens.sand, tokens.accent, isDark ? 0.38 : 0.40)!
            .withValues(alpha: (isDark ? 0.66 : 0.84) * opacity);

    // Grounded contact shadow beneath the wooden pedestal.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, bottomY + 0.6),
        width: plinthHalf * 1.85,
        height: 3.4,
      ),
      Paint()
        ..color = tokens.ink.withValues(
          alpha: (isDark
                  ? (isToday ? 0.42 : 0.26)
                  : (isToday ? 0.18 : 0.11)) *
              opacity,
        ),
    );

    // Lower rounded wooden plinth.
    final plinth = RRect.fromRectAndCorners(
      Rect.fromLTRB(
        cx - plinthHalf,
        collarBottom - 0.8,
        cx + plinthHalf,
        bottomY,
      ),
      topLeft: const Radius.circular(3.5),
      topRight: const Radius.circular(3.5),
      bottomLeft: const Radius.circular(4.5),
      bottomRight: const Radius.circular(4.5),
    );
    canvas.drawRRect(plinth, Paint()..color = bodyColor);

    // Recessed top collar where the glass bell jar seats into the wood.
    final collar = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - collarHalf, topY, cx + collarHalf, collarBottom),
      const Radius.circular(2.4),
    );
    canvas.drawRRect(collar, Paint()..color = collarColor);

    // Warm subtle wood highlight along the upper-left bevel.
    canvas.drawLine(
      Offset(cx - plinthHalf + 4.0, collarBottom + 2.2),
      Offset(cx - plinthHalf * 0.10, collarBottom + 2.2),
      Paint()
        ..color = sheen.withValues(alpha: (isToday ? 0.30 : 0.18) * opacity)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawEmptyDottedBase(
    Canvas canvas, {
    required double cx,
    required double halfW,
    required double topY,
    required double bottomY,
    required double opacity,
  }) {
    final plinthHalf = halfW + 2.5;
    final strokePaint = Paint()
      ..color = tokens.mutedInk.withValues(
        alpha: (isDark ? 0.50 : 0.42) * opacity,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;

    final baseOutline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(cx - plinthHalf, topY + 1.0, cx + plinthHalf, bottomY),
          const Radius.circular(4.0),
        ),
      );
    _drawDashedPath(canvas, baseOutline, strokePaint, dash: 3.0, gap: 2.6);
  }

  void _drawTinyBud(
    Canvas canvas, {
    required Offset base,
    required double growT,
    required Color stemColor,
    required Color budColor,
  }) {
    final stemHeight = 10.5 * growT;
    final tip = Offset(base.dx + 1.0 * growT, base.dy - stemHeight);

    final stem = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        base.dx - 1.2,
        base.dy - stemHeight * 0.5,
        tip.dx,
        tip.dy,
      );
    canvas.drawPath(
      stem,
      Paint()
        ..color = stemColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    final budT = ((growT - 0.15) / 0.85).clamp(0.0, 1.0);
    if (budT <= 0) return;
    final scale = 0.35 + 0.65 * budT;

    _drawBotanicalLeaf(
      canvas,
      origin: Offset(tip.dx, tip.dy + 1.5),
      length: 6.2 * scale,
      width: 3.4 * scale,
      angle: -math.pi * 0.72,
      fillColor: budColor.withValues(alpha: budColor.a * budT),
      veinColor: Colors.transparent,
    );
    _drawBotanicalLeaf(
      canvas,
      origin: Offset(tip.dx, tip.dy + 1.5),
      length: 6.2 * scale,
      width: 3.4 * scale,
      angle: -math.pi * 0.28,
      fillColor: budColor.withValues(alpha: budColor.a * budT),
      veinColor: Colors.transparent,
    );
    canvas.drawCircle(
      Offset(tip.dx, tip.dy - 1.0 * scale),
      2.1 * scale,
      Paint()..color = budColor.withValues(alpha: budColor.a * budT),
    );
  }

  void _drawPlant(
    Canvas canvas, {
    required Offset base,
    required double targetHeight,
    required double maxHalfSpan,
    required double growT,
    required double swaySign,
    required bool isToday,
    required Color stemColor,
    required Color leafColor,
    required Color veinColor,
    required Color crownColor,
  }) {
    // Reserve space for the crown leaf/blossom so the apex aligns cleanly with
    // the dotted level mark at `base.dy - targetHeight`.
    final crownLen = math.min(
      isToday ? 10.5 : 8.5,
      math.max(3.5, targetHeight * 0.36),
    );
    final stemHeight = math.max(targetHeight - crownLen, 5.0);
    final swayAmp = math.min(3.4, maxHalfSpan * 0.20) * (stemHeight / 90).clamp(0.35, 1.0);

    final p0 = base;
    final p1 = Offset(
      base.dx + swaySign * swayAmp,
      base.dy - stemHeight * 0.36,
    );
    final p2 = Offset(
      base.dx - swaySign * swayAmp * 0.8,
      base.dy - stemHeight * 0.72,
    );
    final p3 = Offset(
      base.dx + swaySign * swayAmp * 0.3,
      base.dy - stemHeight,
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
        ..strokeWidth = isToday ? 2.2 : 1.85
        ..strokeCap = StrokeCap.round,
    );

    final List<double> pairPositions;
    if (targetHeight < 22) {
      pairPositions = const [0.55];
    } else if (targetHeight < 44) {
      pairPositions = const [0.38, 0.74];
    } else if (targetHeight < 86) {
      pairPositions = const [0.28, 0.56, 0.82];
    } else {
      pairPositions = const [0.22, 0.44, 0.66, 0.86];
    }

    final maxLeafLen = math.min(isToday ? 13.5 : 11.8, maxHalfSpan * 0.92);

    for (var idx = 0; idx < pairPositions.length; idx++) {
      final pos = pairPositions[idx];
      if (growT <= pos * 0.82) continue;
      final leafT =
          ((growT - pos * 0.82) / (1.0 - pos * 0.82)).clamp(0.0, 1.0);
      final scale = 0.35 + 0.65 * HermesMotion.easeOut.transform(leafT);
      final tangent = metric.getTangentForOffset(metric.length * pos);
      if (tangent == null) continue;

      final sizeBoost = 1.0 - idx * 0.11;
      final heightFactor = (targetHeight / 55.0).clamp(0.62, 1.0);
      final leafLen = maxLeafLen * sizeBoost * heightFactor;
      final leafWid = leafLen * 0.52;
      final spread = 0.14 * (1.0 - leafT);

      _drawBotanicalLeaf(
        canvas,
        origin: tangent.position,
        length: leafLen * scale,
        width: leafWid * scale,
        angle: -math.pi * 0.76 - spread,
        fillColor: leafColor.withValues(alpha: leafColor.a * leafT),
        veinColor: veinColor.withValues(alpha: veinColor.a * leafT),
      );
      _drawBotanicalLeaf(
        canvas,
        origin: tangent.position,
        length: leafLen * scale,
        width: leafWid * scale,
        angle: -math.pi * 0.24 + spread,
        fillColor: leafColor.withValues(alpha: leafColor.a * leafT),
        veinColor: veinColor.withValues(alpha: veinColor.a * leafT),
      );
    }

    // Crown shoot / caramel rosebud at the tip once the stem finishes rising.
    if (growT > 0.68) {
      final tipT = ((growT - 0.68) / 0.32).clamp(0.0, 1.0);
      final tipScale = 0.40 + 0.60 * HermesMotion.easeOut.transform(tipT);
      final tip = metric.getTangentForOffset(metric.length * growT)?.position ??
          p3;
      final crownFill = isToday ? crownColor : leafColor;
      final blossomHighlight = isDark ? tokens.ink : tokens.surface;

      _drawBotanicalLeaf(
        canvas,
        origin: tip,
        length: crownLen * tipScale,
        width: crownLen * 0.56 * tipScale,
        angle: -math.pi * 0.5 + swaySign * 0.06,
        fillColor: crownFill.withValues(alpha: crownFill.a * tipT),
        veinColor: veinColor.withValues(alpha: veinColor.a * tipT),
      );

      // Warm caramel blossom highlight on today's plant inside its bell jar.
      if (isToday) {
        canvas.drawCircle(
          Offset(tip.dx + swaySign * 0.6, tip.dy - crownLen * 0.45 * tipScale),
          2.0 * tipScale,
          Paint()..color = blossomHighlight.withValues(alpha: 0.80 * tipT),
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
          ..strokeWidth = 0.85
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
  bool shouldRepaint(_GlassJarGardenPainter old) =>
      old.progressListenable != progressListenable ||
      old.selectedIndex != selectedIndex ||
      old.isDark != isDark ||
      old.tokens != tokens ||
      old.axisMaxMinutes != axisMaxMinutes ||
      old.days.length != days.length ||
      _daysChanged(old.days, days);

  static bool _daysChanged(List<_JarDay> a, List<_JarDay> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].reclaimedMinutes != b[i].reclaimedMinutes ||
          a[i].screenMinutes != b[i].screenMinutes ||
          a[i].heightRatio != b[i].heightRatio ||
          a[i].date != b[i].date) {
        return true;
      }
    }
    return false;
  }
}
