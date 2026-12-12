import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../services/api_service.dart';
import '../services/screen_time_service.dart' show romaniaDay;
import '../theme.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/hermes_motion.dart';
import '../widgets/loading_view.dart';

/// The goals list. The add/edit form and the richer check-in flow belong to
/// another role; this screen only shows the data and the manual check-in button,
/// so that rule 1 (anything the AI does, the user can do by hand) is visible.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  late Future<List<Goal>> _goalsFuture;
  late final ConfettiController _confetti = ConfettiController(
    duration: const Duration(milliseconds: 700),
  );
  final Set<String> _submittingIds = {};

  @override
  void initState() {
    super.initState();
    _goalsFuture = ApiService.instance.getGoals();
    // Kept alive in the IndexedStack: the mascot may add or edit goals in chat.
    ApiService.instance.dataVersion.addListener(_reload);
  }

  @override
  void dispose() {
    ApiService.instance.dataVersion.removeListener(_reload);
    _confetti.dispose();
    super.dispose();
  }

  void _reload() {
    // Block body on purpose: setState must not get a Future back.
    setState(() {
      _goalsFuture = ApiService.instance.getGoals();
    });
  }

  void _onAddGoal() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Formularul de gol nou: de făcut.')),
    );
  }

  Future<void> _checkinToday(Goal goal) async {
    final id = goal.id;
    if (id == null || _submittingIds.contains(id)) return;
    final messenger = ScaffoldMessenger.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() => _submittingIds.add(id));
    try {
      final saved = await ApiService.instance.addCheckin(Checkin(
        goalId: id,
        date: romaniaDay(ApiService.instance.now()),
        done: true,
      ));
      if (!mounted) return;
      if (goal.isActivity) {
        HapticFeedback.lightImpact();
        if (!reduceMotion) _confetti.play();
      }
      messenger.showSnackBar(SnackBar(content: Text(saved.aiReply ?? 'Bifat.')));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Nu am putut salva check-in-ul. Mai încearcă.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _submittingIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Goluri')),
      floatingActionButton: HermesPressable(
        child: FloatingActionButton.extended(
          onPressed: _onAddGoal,
          icon: const Icon(Icons.add),
          label: const Text('Gol nou'),
        ),
      ),
      body: Stack(
        children: [
          FutureBuilder<List<Goal>>(
            future: _goalsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView();
              }
              if (snapshot.hasError) {
                return ErrorView(error: snapshot.error, onRetry: _reload);
              }
              final goals = snapshot.data!;
              if (goals.isEmpty) {
                return EmptyView(
                  icon: Icons.flag_outlined,
                  title: 'Niciun gol încă',
                  message:
                      'Alege o activitate din viața reală sau o limită pentru o aplicație. '
                      'Poți să-i spui și lui $kMascotName în Chat.',
                  actionLabel: 'Gol nou',
                  onAction: _onAddGoal,
                );
              }
              return RefreshIndicator(
                color: tokens.action,
                onRefresh: () async => _reload(),
                child: HermesContentWidth(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      HermesSpace.m,
                      HermesSpace.s,
                      HermesSpace.m,
                      96,
                    ),
                    itemCount: goals.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(
                        bottom: HermesSpace.s + HermesSpace.xs,
                      ),
                      child: HermesEntrance(
                        index: index,
                        child: _goalCard(context, goals[index]),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          // Short, discreet confetti burst when an activity goal is ticked.
          IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confetti,
                blastDirection: pi / 2,
                blastDirectionality: BlastDirectionality.directional,
                maxBlastForce: 14,
                minBlastForce: 5,
                emissionFrequency: 0.08,
                numberOfParticles: 12,
                gravity: 0.35,
                shouldLoop: false,
                colors: [
                  tokens.action,
                  tokens.accent,
                  HermesColors.sun,
                  HermesColors.meadow,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalCard(BuildContext context, Goal goal) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isSubmitting = goal.id != null && _submittingIds.contains(goal.id);
    final details = goal.isScreenLimit
        ? 'Limită ${prettyMinutes(goal.minutes)} pe zi · ${goal.app}'
        : '${prettyMinutes(goal.minutes)} pe sesiune · ${goal.target} ${goal.unit}';

    final badgeBg = goal.isActivity
        ? tokens.action.withValues(alpha: isDark ? 0.22 : 0.12)
        : tokens.accent.withValues(alpha: isDark ? 0.24 : 0.32);
    final badgeFg = goal.isActivity ? tokens.action : tokens.ink;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(HermesSpace.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    goal.isActivity
                        ? Icons.self_improvement
                        : Icons.hourglass_bottom_rounded,
                    size: 20,
                    color: badgeFg,
                  ),
                ),
                const SizedBox(width: HermesSpace.s + HermesSpace.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style: headline(size: 18).copyWith(color: tokens.ink),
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
                      color: badgeFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: HermesSpace.m),
            const Divider(),
            const SizedBox(height: HermesSpace.s + HermesSpace.xs),
            if (goal.isActivity)
              Align(
                alignment: Alignment.centerLeft,
                child: HermesPressable(
                  enabled: !isSubmitting,
                  child: FilledButton.tonalIcon(
                    onPressed: isSubmitting ? null : () => _checkinToday(goal),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: HermesSpace.m + 2,
                        vertical: HermesSpace.s + 2,
                      ),
                      backgroundColor:
                          tokens.action.withValues(alpha: isDark ? 0.22 : 0.13),
                      foregroundColor: tokens.action,
                      shape: const StadiumBorder(),
                      textStyle: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    icon: isSubmitting
                        ? SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: tokens.action,
                            ),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: const Text('Bifează azi'),
                  ),
                ),
              )
            else
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 16,
                    color: tokens.mutedInk,
                  ),
                  const SizedBox(width: HermesSpace.s - 2),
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
    );
  }
}
