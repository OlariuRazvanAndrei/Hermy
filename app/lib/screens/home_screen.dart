import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/demo_label.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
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
    final brightness = Theme.of(context).brightness;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final doneCount = stats.goals.where((g) => g.doneToday).length;

    return Scaffold(
      body: HabitatScaffold(
        state: stats.mascotState,
        skyFraction: 0.22,
        mascotFraction: 0.66,
        leadingOverlay: ApiService.instance.isSimulated ? const DemoLabel() : null,
        overlay: IconButton(
          onPressed: _reload,
          icon: const Icon(Icons.refresh),
          tooltip: 'Reîmprospătează',
          color: onSkyFor(stats.mascotState, brightness: brightness),
        ),
        onMascotLongPress: _mascotLongPress,
        child: RefreshIndicator(
          color: tokens.action,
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
                const SizedBox(height: HermesSpace.s + HermesSpace.xs),
                // Primary hero metric: measured by the phone (baseline - today).
                HermesEntrance(
                  index: 0,
                  child: StatCard(
                    label: 'Timp recâștigat',
                    value: prettyMinutes(stats.reclaimedMinutes),
                    hint: stats.baselineMinutes == 0
                        ? 'încă nu avem o medie'
                        : 'față de media de ${prettyMinutes(stats.baselineMinutes)}',
                    icon: Icons.volunteer_activism,
                    badge: 'Măsurat',
                    emphasis: StatCardEmphasis.hero,
                  ),
                ),
                const SizedBox(height: HermesSpace.s + HermesSpace.xs),
                // Secondary metrics: "Timp investit în tine" (declared) is always
                // kept separate from "Timp recâștigat" (measured) — never summed.
                HermesEntrance(
                  index: 1,
                  child: _secondaryMetricsRow(stats),
                ),
                const SizedBox(height: HermesSpace.m),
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
                          horizontal: HermesSpace.s + 2,
                          vertical: HermesSpace.xs,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.accent.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$doneCount/${stats.goals.length} bifate',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: tokens.ink,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: HermesSpace.s + HermesSpace.xs),
                if (stats.goals.isEmpty)
                  const EmptyView(
                    compact: true,
                    icon: Icons.flag_outlined,
                    title: 'Nu ai goluri active încă',
                    message:
                        'Adaugă un gol din tab-ul Goluri sau spune-i lui $kMascotName în Chat.',
                  )
                else
                  for (var i = 0; i < stats.goals.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == stats.goals.length - 1
                            ? 0
                            : HermesSpace.s + 2,
                      ),
                      child: HermesEntrance(
                        index: i + 2,
                        child: _goalTile(context, stats.goals[i]),
                      ),
                    ),
                const SizedBox(height: HermesSpace.l),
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
      icon: Icons.self_improvement,
      emphasis: StatCardEmphasis.accent,
    );
    final screenTime = StatCard(
      label: 'Screen time azi',
      value: prettyMinutes(stats.screenTimeTodayMinutes),
      hint: 'serie: ${stats.streakDays} zile la rând',
      icon: Icons.phone_android,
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
              const SizedBox(height: HermesSpace.s + HermesSpace.xs),
              screenTime,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: invested),
              const SizedBox(width: HermesSpace.s + HermesSpace.xs),
              Expanded(child: screenTime),
            ],
          ),
        );
      },
    );
  }

  Widget _goalTile(BuildContext context, GoalProgress progress) {
    final tokens = HermesTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isLimit = progress.limitMinutes != null;
    final isExceeded = isLimit && progress.todayMinutes != null && !progress.doneToday;
    final subtitle = isLimit
        ? '${prettyMinutes(progress.todayMinutes ?? 0)} din '
            '${prettyMinutes(progress.limitMinutes!)} folosite'
        : '${progress.percent}% din țintă · serie ${progress.streakDays} zile';
    final progressValue = (progress.percent.clamp(0, 100)) / 100.0;
    final statusColor = isExceeded
        ? colors.error
        : progress.doneToday
            ? tokens.action
            : tokens.mutedInk;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: HermesSpace.m,
          vertical: HermesSpace.xs,
        ),
        leading: Icon(
          progress.doneToday ? Icons.check_circle : Icons.radio_button_unchecked,
          color: statusColor,
          size: 26,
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
              const SizedBox(height: HermesSpace.s - 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 5,
                  color: isExceeded ? colors.error : tokens.action,
                  backgroundColor: tokens.outline.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
