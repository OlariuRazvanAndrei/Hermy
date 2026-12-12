import 'package:flutter/foundation.dart';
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
import 'add_edit_goal_screen.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/goal_tick.dart';
import '../widgets/hermes_motion.dart';
import '../widgets/hermes_refresh.dart';
import '../widgets/loading_view.dart';
import '../widgets/nature_decor.dart';
import 'goal_detail_screen.dart';

/// The goals list. Shows the active goals, lets the user manually tick
/// activity goals with immediate optimistic feedback, and opens
/// [AddEditGoalScreen] to add, edit or delete one (rule 1: anything the AI
/// does, the user can do by hand).
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  List<Goal>? _goals;
  Object? _error;
  bool _loading = true;

  /// One [ValueNotifier] per goal ID so tapping "Bifează azi" rebuilds ONLY
  /// that goal's card, never the whole screen.
  final Map<String, ValueNotifier<bool>> _doneNotifiers = {};
  final Set<String> _inFlightGoalIds = {};
  int _inFlightOptimistic = 0;

  @override
  void initState() {
    super.initState();
    _load(showSpinner: true);
    // Kept alive in the IndexedStack: the mascot may add or edit goals in chat.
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
    // Skip full reload while our own optimistic check-in is running so the
    // screen stays completely still and only the ticked card animates.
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
      final goalsFuture = ApiService.instance.getGoals();
      // Best-effort stats fetch to show which goals are already ticked today.
      final statsFuture = ApiService.instance
          .getStats()
          .then<Stats?>((s) => s)
          .catchError((_) => null);
      final goals = await goalsFuture;
      final stats = await statsFuture;
      if (!mounted) return;

      final doneById = <String, bool>{
        if (stats != null)
          for (final g in stats.goals) g.goalId: g.doneToday,
      };

      final activeIds = <String>{};
      for (final goal in goals) {
        final id = goal.id;
        if (id == null) continue;
        activeIds.add(id);
        final done = doneById[id] ?? false;
        final existing = _doneNotifiers[id];
        if (existing == null) {
          _doneNotifiers[id] = ValueNotifier<bool>(done);
        } else if (!_inFlightGoalIds.contains(id) && existing.value != done) {
          existing.value = done;
        }
      }
      final staleIds = _doneNotifiers.keys
          .where((id) => !activeIds.contains(id))
          .toList();
      for (final id in staleIds) {
        _doneNotifiers.remove(id)?.dispose();
      }

      setState(() {
        _goals = goals;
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

  ValueNotifier<bool> _notifierFor(Goal goal) {
    final key = goal.id ?? goal.title;
    return _doneNotifiers.putIfAbsent(key, () => ValueNotifier<bool>(false));
  }

  Future<void> _onAddGoal() => _openForm();

  /// Delete lives inside the edit form, behind its confirmation dialog.
  Future<void> _onEditGoal(Goal goal) => _openForm(goal: goal);

  Future<void> _onOpenGoal(Goal goal) async {
    final changed = await GoalDetailScreen.open(context, goal);
    if (changed && mounted) await _load(showSpinner: false);
  }

  Future<void> _openForm({Goal? goal}) async {
    final changed = await AddEditGoalScreen.open(context, goal: goal);
    if (changed && mounted) await _load(showSpinner: false);
  }

  Future<void> _checkinToday(Goal goal) async {
    final id = goal.id;
    if (id == null || _inFlightGoalIds.contains(id)) return;
    final notifier = _notifierFor(goal);
    if (notifier.value) return;

    final messenger = ScaffoldMessenger.of(context);
    final previousDone = notifier.value;

    // Optimistic update: tick only this goal's notifier immediately without
    // triggering setState on GoalsScreen.
    _inFlightGoalIds.add(id);
    _inFlightOptimistic++;
    notifier.value = true;
    HapticFeedback.lightImpact();

    try {
      final saved = await ApiService.instance.addCheckin(
        Checkin(
          goalId: id,
          date: romaniaDay(ApiService.instance.now()),
          done: true,
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(saved.aiReply ?? 'Bifat pentru azi.')),
      );
    } catch (_) {
      // Revert only this card to its previous state if the API call fails.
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: HermesPressable(
        child: FloatingActionButton.extended(
          onPressed: _onAddGoal,
          icon: const PhosphorIcon(
            PhosphorIconsDuotone.plusCircle,
            size: 20,
            duotoneSecondaryOpacity: 0.25,
          ),
          label: const Text('Gol nou'),
        ),
      ),
      body: Column(
        children: [
          const NaturePageHeader(
            title: 'Goluri',
            subtitle: 'Pași mici din viața reală, în ritmul tău',
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading && _goals == null) {
      return const LoadingView();
    }
    if (_error != null && _goals == null) {
      return ErrorView(error: _error, onRetry: () => _load(showSpinner: true));
    }
    final goals = _goals ?? const [];
    if (goals.isEmpty) {
      return EmptyView(
        icon: PhosphorIconsDuotone.plant,
        title: 'Niciun gol încă',
        message:
            'Alege o activitate care îți prinde bine sau o limită blândă pentru o aplicație. '
            'Poți să-i spui și lui $kMascotName în Chat.',
        actionLabel: 'Gol nou',
        onAction: _onAddGoal,
      );
    }
    return HermesRefreshIndicator(
      onRefresh: () => _load(showSpinner: false),
      child: HermesContentWidth(
        // Single calm entrance for the screen's goal list (not per card).
        child: HermesEntrance(
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              HermesSpace.m,
              HermesSpace.s,
              HermesSpace.m,
              104,
            ),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: HermesSpace.m - 2),
                child: _GoalCard(
                  key: ValueKey(goal.id ?? goal.title),
                  goal: goal,
                  doneListenable: _notifierFor(goal),
                  onCheckin: () => _checkinToday(goal),
                  onEdit: () => _onEditGoal(goal),
                  onOpen: () => _onOpenGoal(goal),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Isolated goal card that listens only to its own [doneListenable].
class _GoalCard extends StatelessWidget {
  const _GoalCard({
    super.key,
    required this.goal,
    required this.doneListenable,
    required this.onCheckin,
    required this.onEdit,
    required this.onOpen,
  });

  final Goal goal;
  final ValueListenable<bool> doneListenable;
  final VoidCallback onCheckin;
  final VoidCallback onEdit;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final details = goal.isScreenLimit
        ? 'Limită ${prettyMinutes(goal.minutes)} pe zi · ${goal.app}'
        : '${prettyMinutes(goal.minutes)} pe sesiune · ${goal.target} ${goal.unit}';

    final isActivity = goal.isActivity;
    final badgeBg = isActivity
        ? tokens.sand.withValues(alpha: isDark ? 0.18 : 0.45)
        : tokens.action.withValues(alpha: isDark ? 0.16 : 0.09);
    final iconFg = isActivity ? tokens.accentStrong : tokens.ink;

    return Card(
      margin: EdgeInsets.zero,
      color: isActivity ? tokens.surface : tokens.secondarySurface,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(HermesSpace.m + 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(HermesRadius.badge),
                    ),
                    child: Center(
                      child: PhosphorIcon(
                        isActivity
                            ? PhosphorIconsDuotone.plant
                            : PhosphorIconsDuotone.hourglassMedium,
                        size: 22,
                        color: iconFg,
                        duotoneSecondaryOpacity: 0.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: HermesSpace.m - 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.title,
                          style: headline(size: 19).copyWith(color: tokens.ink),
                        ),
                        const SizedBox(height: HermesSpace.xs),
                        Text(
                          details,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: HermesSpace.s),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: HermesSpace.s + 2,
                      vertical: HermesSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      goal.type.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editează golul',
                    visualDensity: VisualDensity.compact,
                    onPressed: onEdit,
                    icon: PhosphorIcon(
                      PhosphorIconsDuotone.pencilSimple,
                      size: 20,
                      color: tokens.mutedInk,
                      duotoneSecondaryOpacity: 0.25,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HermesSpace.m),
              const Divider(),
              const SizedBox(height: HermesSpace.s + HermesSpace.xs),
              if (isActivity)
                ValueListenableBuilder<bool>(
                  valueListenable: doneListenable,
                  builder: (context, done, _) =>
                      GoalCheckinControl(done: done, onTap: onCheckin),
                )
              else
                Row(
                  children: [
                    PhosphorIcon(
                      PhosphorIconsDuotone.sparkle,
                      size: 17,
                      color: tokens.mutedInk,
                      duotoneSecondaryOpacity: 0.25,
                    ),
                    const SizedBox(width: HermesSpace.s),
                    Expanded(
                      child: Text(
                        'Se verifică automat din screen time.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.mutedInk,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
