import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../config.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../services/screen_time_service.dart' show romaniaDay;
import '../theme.dart';
import '../widgets/demo_label.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/goal_tick.dart';
import '../widgets/habitat_scaffold.dart';
import '../widgets/hermes_motion.dart';
import '../widgets/hermes_refresh.dart';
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
  Stats? _stats;
  Object? _error;
  bool _loading = true;

  /// One [ValueNotifier] per goal ID so tapping the circle on Acasă animates
  /// immediately without unmounting the screen or flashing [LoadingView].
  final Map<String, ValueNotifier<bool>> _doneNotifiers = {};
  final Set<String> _inFlightGoalIds = {};
  int _inFlightOptimistic = 0;

  @override
  void initState() {
    super.initState();
    _load(showSpinner: true);
    // This tab stays alive in the IndexedStack, so reload when data changes.
    ApiService.instance.dataVersion.addListener(_onExternalDataChange);
  }

  @override
  void dispose() {
    ApiService.instance.dataVersion.removeListener(_onExternalDataChange);
    for (final notifier in _doneNotifiers.values) {
      notifier.dispose();
    }
    super.dispose();
  }

  void _onExternalDataChange() {
    // Wait until our own optimistic check-in finishes writing before fetching
    // updated stats, keeping the tick animation completely uninterrupted.
    if (_inFlightOptimistic > 0) return;
    _load(showSpinner: false);
  }

  Future<void> _load({required bool showSpinner}) async {
    if (showSpinner && !_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final stats = await ApiService.instance.getStats();
      if (!mounted) return;

      final activeIds = <String>{};
      for (final goal in stats.goals) {
        activeIds.add(goal.goalId);
        final existing = _doneNotifiers[goal.goalId];
        if (existing == null) {
          _doneNotifiers[goal.goalId] = ValueNotifier<bool>(goal.doneToday);
        } else if (!_inFlightGoalIds.contains(goal.goalId) &&
            existing.value != goal.doneToday) {
          existing.value = goal.doneToday;
        }
      }
      final staleIds =
          _doneNotifiers.keys.where((id) => !activeIds.contains(id)).toList();
      for (final id in staleIds) {
        _doneNotifiers.remove(id)?.dispose();
      }

      setState(() {
        _stats = stats;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  ValueNotifier<bool> _notifierFor(GoalProgress progress) =>
      _doneNotifiers.putIfAbsent(
        progress.goalId,
        () => ValueNotifier<bool>(progress.doneToday),
      );

  Future<void> _checkinFromHome(GoalProgress progress) async {
    if (progress.type != GoalType.activity) return;
    final id = progress.goalId;
    if (id.isEmpty || _inFlightGoalIds.contains(id)) return;
    final notifier = _notifierFor(progress);
    if (notifier.value) return;

    final messenger = ScaffoldMessenger.of(context);
    final previousDone = notifier.value;

    _inFlightGoalIds.add(id);
    _inFlightOptimistic++;
    notifier.value = true;
    HapticFeedback.lightImpact();

    var succeeded = false;
    try {
      final saved = await ApiService.instance.addCheckin(Checkin(
        goalId: id,
        date: romaniaDay(ApiService.instance.now()),
        done: true,
      ));
      succeeded = true;
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(saved.aiReply ?? 'Bifat pentru azi.')),
      );
    } catch (_) {
      if (mounted) {
        notifier.value = previousDone;
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Nu am putut salva check-in-ul. Mai încearcă.'),
          ),
        );
      }
    } finally {
      _inFlightGoalIds.remove(id);
      _inFlightOptimistic = (_inFlightOptimistic - 1).clamp(0, 999);
    }

    // Refresh mascot mood, invested time, and goal percentages in place
    // without replacing the screen with LoadingView.
    if (succeeded && mounted) {
      await _load(showSpinner: false);
    }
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
    if (_loading && _stats == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acasă')),
        body: const LoadingView(),
      );
    }
    if (_error != null && _stats == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acasă')),
        body: ErrorView(
          error: _error,
          onRetry: () => _load(showSpinner: true),
        ),
      );
    }
    return _loadedBody(context, _stats!);
  }

  Widget _loadedBody(BuildContext context, Stats stats) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brightness = Theme.of(context).brightness;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final doneCount = stats.goals
        .where((g) => _doneNotifiers[g.goalId]?.value ?? g.doneToday)
        .length;
    final allDone = stats.goals.isNotEmpty && doneCount == stats.goals.length;

    return Scaffold(
      body: HabitatScaffold(
        state: stats.mascotState,
        skyFraction: 0.22,
        mascotFraction: 0.66,
        leadingOverlay:
            ApiService.instance.isSimulated ? const DemoLabel() : null,
        overlay: HermesRefreshButton(
          onRefresh: () => _load(showSpinner: false),
          color: onSkyFor(stats.mascotState, brightness: brightness),
        ),
        onMascotLongPress: _mascotLongPress,
        child: HermesRefreshIndicator(
          onRefresh: () => _load(showSpinner: false),
          child: HermesContentWidth(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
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
                              ? tokens.success
                                  .withValues(alpha: isDark ? 0.24 : 0.22)
                              : tokens.secondarySurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$doneCount/${stats.goals.length} bifate',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color:
                                    allDone ? tokens.successInk : tokens.ink,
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
                    style:
                        mascotVoice(size: 14).copyWith(color: tokens.mutedInk),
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
    final isActivity = progress.type == GoalType.activity && !isLimit;
    final subtitle = isLimit
        ? '${prettyMinutes(progress.todayMinutes ?? 0)} din '
            '${prettyMinutes(progress.limitMinutes!)} folosite'
        : '${progress.percent}% din țintă · serie ${progress.streakDays} zile';
    final progressValue = (progress.percent.clamp(0, 100)) / 100.0;

    return ValueListenableBuilder<bool>(
      key: ValueKey('home-goal-${progress.goalId}'),
      valueListenable: _notifierFor(progress),
      builder: (context, done, _) {
        final isExceeded =
            isLimit && progress.todayMinutes != null && !done;
        final barColor = isExceeded
            ? tokens.danger
            : done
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
              key: ValueKey('home-tick-${progress.goalId}'),
              done: done,
              exceeded: isExceeded,
              onTap: isActivity ? () => _checkinFromHome(progress) : null,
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
      },
    );
  }
}
