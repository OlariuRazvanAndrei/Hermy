import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../config.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/demo_label.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/goal_tick.dart';
import '../widgets/habitat_scaffold.dart';
import '../widgets/hermes_motion.dart';
import '../widgets/loading_view.dart';
import '../widgets/stat_card.dart';

/// Home: the mascot in its habitat, reclaimed time vs invested time (always
/// separate), today's screen time, and today's goals.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onCheckinNow});

  /// Hidden "Check-in acum": long press on the mascot. Only active in demo
  /// mode or debug builds (see [kHiddenToolsEnabled]).
  final VoidCallback? onCheckinNow;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<Stats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = ApiService.instance.getStats();
    // This tab stays alive in the IndexedStack, so reload when data changes.
    ApiService.instance.dataVersion.addListener(_reload);
  }

  @override
  void dispose() {
    ApiService.instance.dataVersion.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    // Block body on purpose: setState must not get a Future back.
    setState(() {
      _statsFuture = ApiService.instance.getStats();
    });
  }

  VoidCallback? get _mascotLongPress {
    final onCheckinNow = widget.onCheckinNow;
    if (!kHiddenToolsEnabled || onCheckinNow == null) return null;
    return () {
      // Invisible on purpose: a small vibration is the only sign that it worked.
      HapticFeedback.mediumImpact();
      onCheckinNow();
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Stats>(
      future: _statsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('Acasă')),
            body: const LoadingView(),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Acasă')),
            body: ErrorView(error: snapshot.error, onRetry: _reload),
          );
        }
        return _loadedBody(context, snapshot.data!);
      },
    );
  }

  Widget _loadedBody(BuildContext context, Stats stats) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brightness = Theme.of(context).brightness;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final doneCount = stats.goals.where((g) => g.doneToday).length;
    final allDone = stats.goals.isNotEmpty && doneCount == stats.goals.length;

    return Scaffold(
      body: HabitatScaffold(
        state: stats.mascotState,
        skyFraction: 0.22,
        mascotFraction: 0.66,
        leadingOverlay: ApiService.instance.isSimulated ? const DemoLabel() : null,
        overlay: IconButton(
          onPressed: _reload,
          icon: const PhosphorIcon(
            PhosphorIconsDuotone.arrowsClockwise,
            size: 22,
            duotoneSecondaryOpacity: 0.25,
          ),
          tooltip: 'Reîmprospătează',
          color: onSkyFor(stats.mascotState, brightness: brightness),
        ),
        onMascotLongPress: _mascotLongPress,
        child: RefreshIndicator(
          color: tokens.accentStrong,
          onRefresh: () async => _reload(),
          child: HermesContentWidth(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                HermesSpace.m,
                HermesSpace.m,
                HermesSpace.m,
                HermesSpace.l,
              ),
              children: [
                AnimatedSwitcher(
                  duration: reduceMotion ? Duration.zero : HermesMotion.quick,
                  child: Align(
                    key: ValueKey(stats.mascotMessage),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      stats.mascotMessage,
                      style: mascotVoice(size: 18).copyWith(color: tokens.ink),
                    ),
                  ),
                ),
                const SizedBox(height: HermesSpace.s + 4),
                // Primary hero metric: measured by the phone (baseline - today).
                // One calm entrance on the screen's single focal element.
                HermesEntrance(
                  child: StatCard(
                    label: 'Timp recâștigat',
                    value: prettyMinutes(stats.reclaimedMinutes),
                    hint: stats.baselineMinutes == 0
                        ? 'încă strângem primele zile pentru medie'
                        : 'față de media de ${prettyMinutes(stats.baselineMinutes)}',
                    icon: PhosphorIconsDuotone.sunHorizon,
                    badge: 'Măsurat',
                    emphasis: StatCardEmphasis.hero,
                  ),
                ),
                const SizedBox(height: HermesSpace.s + 4),
                // Secondary metrics: "Timp investit în tine" (declared) is always
                // kept separate from "Timp recâștigat" (measured) — never summed.
                _secondaryMetricsRow(stats),
                const SizedBox(height: HermesSpace.m + 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Golurile tale azi',
                        style: headline(size: 20).copyWith(color: tokens.ink),
                      ),
                    ),
                    if (stats.goals.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: HermesSpace.s + 4,
                          vertical: HermesSpace.xs + 1,
                        ),
                        decoration: BoxDecoration(
                          color: allDone
                              ? tokens.success.withValues(alpha: isDark ? 0.24 : 0.22)
                              : tokens.secondarySurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$doneCount/${stats.goals.length} bifate',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: allDone ? tokens.successInk : tokens.ink,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: HermesSpace.s + 4),
                if (stats.goals.isEmpty)
                  const EmptyView(
                    compact: true,
                    icon: PhosphorIconsDuotone.plant,
                    title: 'Nu ai goluri active încă',
                    message:
                        'Adaugă o activitate din Goluri sau spune-i lui $kMascotName în Chat.',
                  )
                else
                  for (var i = 0; i < stats.goals.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == stats.goals.length - 1
                            ? 0
                            : HermesSpace.s + 2,
                      ),
                      child: _goalTile(context, stats.goals[i]),
                    ),
                const SizedBox(height: HermesSpace.l + 4),
                Center(
                  child: Text(
                    'Celelalte aplicații vor timpul tău.\nA noastră vrea să ți-l dea înapoi.',
                    textAlign: TextAlign.center,
                    style: mascotVoice(size: 14).copyWith(color: tokens.mutedInk),
                  ),
                ),
                const SizedBox(height: HermesSpace.s),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _secondaryMetricsRow(Stats stats) {
    final invested = StatCard(
      label: 'Timp investit în tine',
      value: prettyMinutes(stats.investedMinutes),
      hint: 'din golurile bifate azi',
      icon: PhosphorIconsDuotone.plant,
      emphasis: StatCardEmphasis.accent,
    );
    final screenTime = StatCard(
      label: 'Screen time azi',
      value: prettyMinutes(stats.screenTimeTodayMinutes),
      hint: 'serie: ${stats.streakDays} zile la rând',
      icon: PhosphorIconsDuotone.deviceMobile,
      emphasis: StatCardEmphasis.standard,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Stack vertically only on very narrow viewports so cards never cramp.
        if (constraints.maxWidth < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              invested,
              const SizedBox(height: HermesSpace.m - 2),
              screenTime,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: invested),
              const SizedBox(width: HermesSpace.m - 2),
              Expanded(child: screenTime),
            ],
          ),
        );
      },
    );
  }

  Widget _goalTile(BuildContext context, GoalProgress progress) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final isLimit = progress.limitMinutes != null;
    final isExceeded = isLimit && progress.todayMinutes != null && !progress.doneToday;
    final subtitle = isLimit
        ? '${prettyMinutes(progress.todayMinutes ?? 0)} din '
            '${prettyMinutes(progress.limitMinutes!)} folosite'
        : '${progress.percent}% din țintă · serie ${progress.streakDays} zile';
    final progressValue = (progress.percent.clamp(0, 100)) / 100.0;
    final barColor = isExceeded
        ? tokens.danger
        : progress.doneToday
            ? tokens.success
            : tokens.accent;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: HermesSpace.m,
          vertical: HermesSpace.xs + 2,
        ),
        leading: GoalTickBadge(
          done: progress.doneToday,
          exceeded: isExceeded,
        ),
        title: Text(
          progress.title,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: HermesSpace.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: HermesSpace.s),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 6,
                  color: barColor,
                  backgroundColor:
                      tokens.sand.withValues(alpha: isDark ? 0.22 : 0.52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
