import 'package:material_ui/material_ui.dart';

import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../services/screen_time_service.dart' show romaniaDay;
import '../theme.dart';
import '../widgets/error_view.dart';
import '../widgets/goal_calendar.dart';
import '../widgets/loading_view.dart';
import 'add_edit_goal_screen.dart';

/// One goal in detail (issues #3, #23): progress bar, streak, calendar and,
/// for `activity` goals, the manual check-in. All numbers come from `/stats`;
/// the app only displays them. Pops `true` when the goal was changed, so the
/// list behind it reloads.
class GoalDetailScreen extends StatefulWidget {
  const GoalDetailScreen({required this.goal, super.key});

  final Goal goal;

  static Future<bool> open(BuildContext context, Goal goal) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => GoalDetailScreen(goal: goal)),
    );
    return changed ?? false;
  }

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  late Goal _goal = widget.goal;
  final _noteController = TextEditingController();
  GoalProgress? _progress;
  List<Checkin> _checkins = const [];
  Object? _error;
  bool _loading = true;
  bool _saving = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  DateTime get _today => romaniaDay(ApiService.instance.now());

  Future<void> _load() async {
    final goalId = _goal.id;
    if (goalId == null) return;
    try {
      final stats = await ApiService.instance.getStats();
      final checkins = await ApiService.instance.getCheckins(goalId: goalId);
      if (!mounted) return;
      setState(() {
        _progress = stats.goals.where((p) => p.goalId == goalId).firstOrNull;
        _checkins = checkins;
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

  Future<void> _saveCheckin({required bool done}) async {
    final goalId = _goal.id;
    if (_saving || goalId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final note = _noteController.text.trim();
      final saved = await ApiService.instance.addCheckin(
        Checkin(
          goalId: goalId,
          date: _today,
          done: done,
          note: note.isEmpty ? null : note,
        ),
      );
      _changed = true;
      _noteController.clear();
      await _load();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            saved.aiReply ?? (done ? 'Bifat pentru azi.' : 'Notat.'),
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Nu am putut salva check-in-ul. Mai încearcă.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit() async {
    final changed = await AddEditGoalScreen.open(context, goal: _goal);
    if (!changed || !mounted) return;
    // The form also deletes: a goal that no longer exists closes this screen too.
    final goals = await ApiService.instance.getGoals();
    if (!mounted) return;
    final updated = goals.where((g) => g.id == _goal.id).firstOrNull;
    if (updated == null) {
      Navigator.of(context).pop(true);
      return;
    }
    _changed = true;
    setState(() => _goal = updated);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_goal.title),
          actions: [
            IconButton(
              tooltip: 'Editează golul',
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    if (_error != null) return ErrorView(error: _error, onRetry: _load);
    return ListView(
      padding: const EdgeInsets.all(HermesSpace.m),
      children: [
        _ProgressSection(goal: _goal, progress: _progress),
        const SizedBox(height: HermesSpace.l),
        GoalCalendar(
          doneDays: _doneDays(),
          today: _today,
          firstDay: _goal.startDate,
        ),
        if (_goal.isActivity) ...[
          const SizedBox(height: HermesSpace.l),
          _checkinSection(),
        ],
      ],
    );
  }

  /// Screen-limit goals have no check-ins; their days are not marked here.
  Set<DateTime> _doneDays() => {
    for (final checkin in _checkins)
      if (checkin.done) checkin.date,
  };

  Widget _checkinSection() {
    final doneToday = _progress?.doneToday ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _noteController,
          enabled: !_saving,
          maxLength: 200,
          decoration: const InputDecoration(labelText: 'Notă (opțional)'),
        ),
        const SizedBox(height: HermesSpace.s),
        FilledButton(
          onPressed: _saving ? null : () => _saveCheckin(done: true),
          child: Text(doneToday ? 'Am făcut azi (bifat)' : 'Am făcut azi'),
        ),
        const SizedBox(height: HermesSpace.s),
        OutlinedButton(
          onPressed: _saving ? null : () => _saveCheckin(done: false),
          child: const Text('N-am făcut azi'),
        ),
      ],
    );
  }
}

class _ProgressSection extends StatelessWidget {
  const _ProgressSection({required this.goal, required this.progress});

  final Goal goal;
  final GoalProgress? progress;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final percent = progress?.percent ?? 0;
    final streak = progress?.streakDays ?? 0;
    final remaining = goal.isActivity ? _remainingText(percent) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          goal.isScreenLimit
              ? 'Limită ${prettyMinutes(goal.minutes)} pe zi · ${goal.app}'
              : '${prettyMinutes(goal.minutes)} pe sesiune · ${goal.target} ${goal.unit}',
          style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
        ),
        const SizedBox(height: HermesSpace.m),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 12,
            semanticsLabel: 'Progres $percent%',
          ),
        ),
        const SizedBox(height: HermesSpace.s),
        Text(
          '$percent%',
          style: textTheme.titleLarge?.copyWith(color: tokens.ink),
        ),
        if (remaining != null)
          Text(
            remaining,
            style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
          ),
        const SizedBox(height: HermesSpace.m),
        Text(
          streak == 1 ? 'Serie: 1 zi la rând' : 'Serie: $streak zile la rând',
          style: textTheme.titleSmall?.copyWith(color: tokens.ink),
        ),
        if (goal.isScreenLimit && progress?.todayMinutes != null)
          Padding(
            padding: const EdgeInsets.only(top: HermesSpace.xs),
            child: Text(
              'Azi: ${prettyMinutes(progress!.todayMinutes!)} din ${prettyMinutes(goal.minutes)}',
              style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
            ),
          ),
      ],
    );
  }

  /// Display-only arithmetic on the backend's percent: how many of the target
  /// units are left. The percent itself is never recomputed here.
  String _remainingText(int percent) {
    final left = (goal.target - (goal.target * percent / 100).round()).clamp(
      0,
      goal.target,
    );
    return left == 0
        ? 'Ținta e atinsă!'
        : 'Mai ai $left ${goal.unit} până la țintă';
  }
}
