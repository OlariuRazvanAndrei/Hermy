import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import '../services/api_service.dart' show prettyMinutes;
import '../theme.dart';

/// 7-day screen time bar chart with a dashed baseline reference line.
///
/// Oldest day is on the left, today ("Azi") on the right. Days without data
/// render as empty slots rather than pretending to be 0 minutes.
class ScreenTimeWeekChart extends StatelessWidget {
  const ScreenTimeWeekChart({
    super.key,
    required this.entries,
    required this.today,
    required this.baselineMinutes,
  });

  final List<ScreenTimeEntry> entries;
  final DateTime today;
  final int baselineMinutes;

  static const List<String> _shortWeekdays = [
    'Lu',
    'Ma',
    'Mi',
    'Jo',
    'Vi',
    'Sâ',
    'Du',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final totals = <DateTime, int>{};
    for (final entry in entries) {
      final day = dayOnly(entry.date);
      totals[day] = (totals[day] ?? 0) + entry.minutes;
    }

    final days = [
      for (var ago = 6; ago >= 0; ago--)
        DateTime(today.year, today.month, today.day - ago),
    ];
    final values = [for (final day in days) totals[day]];
    final hasAnyData = values.any((v) => v != null);

    var peak = baselineMinutes;
    for (final v in values) {
      if (v != null && v > peak) peak = v;
    }
    // Round maxY up to clean 2-hour or 1-hour steps with headroom for baseline label.
    final rawMax = max(peak + 45, 120);
    final intervalMinutes = rawMax > 360 ? 120.0 : 60.0;
    final maxY = ((rawMax / intervalMinutes).ceil() * intervalMinutes).toDouble();
    final hasOverBaseline = baselineMinutes > 0 &&
        values.any((v) => v != null && v > baselineMinutes);

    final todayColor = isDark ? tokens.accent : tokens.accentStrong;
    final pastColor =
        isDark ? tokens.sand.withValues(alpha: 0.42) : tokens.sand;
    final overColor = tokens.danger;

    final semanticsSummary = baselineMinutes > 0
        ? 'Grafic screen time pe ultimele 7 zile, cu media de referință '
            '${prettyMinutes(baselineMinutes)}.'
        : 'Grafic screen time pe ultimele 7 zile.';

    return Semantics(
      label: semanticsSummary,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            HermesSpace.m + 2,
            HermesSpace.m + 2,
            HermesSpace.m + 2,
            HermesSpace.m,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: HermesSpace.m,
                runSpacing: HermesSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _legendDot(context, todayColor, 'Azi'),
                  _legendDot(context, pastColor, 'Zile trecute'),
                  if (hasOverBaseline)
                    _legendDot(context, overColor, 'Peste medie'),
                ],
              ),
              const SizedBox(height: HermesSpace.m),
              SizedBox(
                height: 206,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: intervalMinutes,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: tokens.outline.withValues(alpha: 0.55),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    extraLinesData: baselineMinutes > 0
                        ? ExtraLinesData(
                            horizontalLines: [
                              HorizontalLine(
                                y: baselineMinutes.toDouble(),
                                color: tokens.mutedInk,
                                strokeWidth: 1.5,
                                dashArray: [6, 4],
                                label: HorizontalLineLabel(
                                  show: true,
                                  alignment: Alignment.topRight,
                                  padding: const EdgeInsets.only(
                                    right: 4,
                                    bottom: 2,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: tokens.mutedInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  labelResolver: (_) =>
                                      'Media ${prettyMinutes(baselineMinutes)}',
                                ),
                              ),
                            ],
                          )
                        : const ExtraLinesData(),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: intervalMinutes,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.max && value % intervalMinutes != 0) {
                              return const SizedBox.shrink();
                            }
                            final hours = (value / 60).round();
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(
                                '${hours}h',
                                textAlign: TextAlign.right,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: tokens.mutedInk,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, _) {
                            final index = value.round();
                            if (index < 0 || index >= days.length) {
                              return const SizedBox.shrink();
                            }
                            final isToday = index == days.length - 1;
                            final label = isToday
                                ? 'Azi'
                                : _shortWeekdays[days[index].weekday - 1];
                            return Padding(
                              padding: const EdgeInsets.only(top: HermesSpace.s),
                              child: Text(
                                label,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isToday ? todayColor : tokens.mutedInk,
                                  fontWeight: isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => tokens.ink,
                        tooltipBorderRadius: BorderRadius.circular(14),
                        tooltipPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final day = days[group.x];
                          final minutes = values[group.x];
                          final isToday = group.x == days.length - 1;
                          final dayLabel =
                              isToday ? 'Azi, până acum' : dateToJson(day);
                          final valueLabel = minutes == null
                              ? 'fără date'
                              : prettyMinutes(minutes);
                          return BarTooltipItem(
                            '$dayLabel\n$valueLabel',
                            (theme.textTheme.labelSmall ?? const TextStyle())
                                .copyWith(
                              color: tokens.background,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < days.length; i++)
                        _barGroup(
                          x: i,
                          minutes: values[i],
                          maxY: maxY,
                          isToday: i == days.length - 1,
                          todayColor: todayColor,
                          pastColor: pastColor,
                          overColor: overColor,
                          trackColor: tokens.sand.withValues(
                            alpha: isDark ? 0.14 : 0.24,
                          ),
                        ),
                    ],
                  ),
                  duration: reduceMotion ? Duration.zero : HermesMotion.page,
                  curve: HermesMotion.easeOut,
                ),
              ),
              if (!hasAnyData)
                Padding(
                  padding: const EdgeInsets.only(top: HermesSpace.s),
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

  BarChartGroupData _barGroup({
    required int x,
    required int? minutes,
    required double maxY,
    required bool isToday,
    required Color todayColor,
    required Color pastColor,
    required Color overColor,
    required Color trackColor,
  }) {
    final hasValue = minutes != null;
    final isOverBaseline =
        hasValue && baselineMinutes > 0 && minutes > baselineMinutes;
    final barColor = !hasValue
        ? Colors.transparent
        : isOverBaseline
            ? overColor
            : isToday
                ? todayColor
                : pastColor;

    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: hasValue ? minutes.toDouble() : 0,
          width: 20,
          color: barColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: maxY,
            color: trackColor,
          ),
        ),
      ],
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
