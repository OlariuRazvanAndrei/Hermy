import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../models/goal.dart';
import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/nudge_rules.dart';
import '../services/screen_time_service.dart';
import '../widgets/demo_label.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/stat_card.dart';
import '../widgets/usage_access_view.dart';

/// Screen time: today and the time reclaimed, limits, top apps, last 7 days.
/// Limits and metrics come from `/stats`; this screen only displays them.
class ScreenTimeScreen extends StatefulWidget {
  const ScreenTimeScreen({super.key});

  @override
  State<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

typedef _ScreenData = ({
  Stats stats,
  List<ScreenTimeEntry> entries,
  List<Goal> goals,
});

class _ScreenTimeScreenState extends State<ScreenTimeScreen> {
  late Future<_ScreenData> _dataFuture;
  late final AppLifecycleListener _lifecycle;

  /// Null until the first check finishes.
  UsageAccess? _access;
  bool _skipped = false;
  bool _syncFailed = false;

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetch();
    // A write only reloads the screen. It must never call _sync: sync uploads,
    // the upload bumps dataVersion, and that would loop forever.
    ApiService.instance.dataVersion.addListener(_reload);
    // Also covers coming back from the Android settings screen.
    _lifecycle = AppLifecycleListener(onResume: _sync);
    // All tabs are built at startup (IndexedStack), so this is the startup sync.
    _sync();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    ApiService.instance.dataVersion.removeListener(_reload);
    super.dispose();
  }

  Future<_ScreenData> _fetch() async {
    final (stats, entries, goals) = await (
      ApiService.instance.getStats(),
      ApiService.instance.getScreenTime(),
      ApiService.instance.getGoals(),
    ).wait;
    return (stats: stats, entries: entries, goals: goals);
  }

  void _reload() {
    // Block body on purpose: setState must not get a Future back.
    setState(() {
      _dataFuture = _fetch();
    });
  }

  Future<void> _sync() async {
    UsageAccess? access;
    try {
      access = await ScreenTimeService.instance.sync();
    } catch (e) {
      debugPrint('Screen time sync failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _syncFailed = access == null;
      _access = access ?? _access;
      if (access == UsageAccess.granted) _skipped = false;
    });
    // A successful upload already reloaded us through dataVersion.
    if (access != UsageAccess.granted) _reload();
  }

  Future<void> _openSettings() async {
    try {
      await ScreenTimeService.instance.openSettings();
    } catch (e) {
      debugPrint('Could not open usage access settings: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Nu am putut deschide setările. Caută „Usage access” '
            'în setările telefonului.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen time'),
        actions: [
          IconButton(
            tooltip: 'Reîmprospătează',
            onPressed: _sync,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_access == null && !_syncFailed) {
      return const LoadingView();
    }
    if (_access == UsageAccess.denied && !_skipped) {
      return UsageAccessView(
        onOpenSettings: _openSettings,
        onSkip: () => setState(() => _skipped = true),
      );
    }
    return FutureBuilder<_ScreenData>(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ErrorView(error: snapshot.error, onRetry: _sync);
        }
        // While reloading, keep the old numbers on screen instead of a spinner.
        if (!snapshot.hasData) {
          return const LoadingView();
        }
        return _content(snapshot.data!);
      },
    );
  }

  Widget _content(_ScreenData data) {
    final stats = data.stats;
    final today = romaniaDay(ApiService.instance.now());
    final todayEntries =
        data.entries.where((e) => dayOnly(e.date) == today).toList()
          ..sort((a, b) => b.minutes.compareTo(a.minutes));
    final topApps = todayEntries.take(5).toList();
    final limits = stats.goals.where((g) => g.limitMinutes != null).toList();
    final isDemo = ApiService.instance.screenTimeIsSimulated;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isDemo || _access == UsageAccess.denied) _sourceBanner(isDemo),
        if (_syncFailed)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Nu am putut actualiza datele de pe telefon. '
                'Apasă pe reîmprospătare.'),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: StatCard(
                label: 'Total azi',
                value: prettyMinutes(stats.screenTimeTodayMinutes),
                hint: 'azi, până acum',
                icon: Icons.phone_android,
              ),
            ),
            Expanded(
              child: StatCard(
                label: 'Timp recâștigat',
                value: prettyMinutes(stats.reclaimedMinutes),
                hint: stats.baselineMinutes == 0
                    ? 'încă nu avem o medie'
                    : 'azi, până acum',
                icon: Icons.volunteer_activism,
              ),
            ),
          ],
        ),
        _sectionTitle('Limite'),
        if (limits.isEmpty) const Text('Nu ai nicio limită setată.'),
        ...limits.map((limit) => _limitRow(limit, data)),
        _sectionTitle('Top aplicații azi'),
        if (topApps.isEmpty) const Text('Încă nu sunt date pentru azi.'),
        ...topApps.map((e) => _barRow(
              title: e.displayName,
              value: prettyMinutes(e.minutes),
              fraction: e.minutes / topApps.first.minutes,
            )),
        _sectionTitle('Ultimele 7 zile'),
        ..._dayRows(data.entries, today),
      ],
    );
  }

  /// "Date demo" while the numbers are simulated, and a way to turn on the
  /// real measurement while access is missing (with the real backend too).
  Widget _sourceBanner(bool isDemo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          if (isDemo) const DemoLabel(),
          if (_access == UsageAccess.denied) ...[
            const Spacer(),
            TextButton(
              onPressed: _openSettings,
              child: const Text('Activează datele reale'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _limitRow(GoalProgress limit, _ScreenData data) {
    final used = limit.todayMinutes;
    final row = _barRow(
      title: limit.title,
      value: used == null
          ? 'fără date azi'
          : '$used din ${limit.limitMinutes} min',
      fraction: limit.percent / 100,
      color: used != null && !limit.doneToday
          ? Theme.of(context).colorScheme.error
          : null,
    );
    if (!kHiddenToolsEnabled) return row;
    // Hidden demo trigger: long press sends a mascot nudge right away.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => _triggerDemoNudge(limit, data),
      child: row,
    );
  }

  Future<void> _triggerDemoNudge(GoalProgress limit, _ScreenData data) async {
    HapticFeedback.lightImpact();
    final now = ApiService.instance.now();
    final today = romaniaDay(now);

    Goal? matched;
    for (final g in data.goals) {
      if (g.id == limit.goalId && g.isScreenLimit) {
        matched = g;
        break;
      }
    }
    if (matched == null) return;

    final todayMinutesByApp = <String, int>{};
    final appLabels = <String, String>{};
    for (final e in data.entries) {
      if (dayOnly(e.date) != today) continue;
      todayMinutesByApp[e.app] = (todayMinutesByApp[e.app] ?? 0) + e.minutes;
      if (e.appLabel != null && e.appLabel!.trim().isNotEmpty) {
        appLabels[e.app] = e.appLabel!;
      }
    }

    final doneActivityGoalIds = data.stats.goals
        .where((g) => g.type == GoalType.activity && g.doneToday)
        .map((g) => g.goalId)
        .toSet();

    final evaluated = evaluateNudges(
      goals: [
        matched,
        ...data.goals.where((g) => g.isActivity),
      ],
      todayMinutesByApp: todayMinutesByApp,
      alreadySent: const {},
      now: now,
      appLabels: appLabels,
      doneActivityGoalIds: doneActivityGoalIds,
      ignoreQuietHours: true,
      ignoreAlreadySent: true,
    );

    final Nudge nudge;
    if (evaluated.isNotEmpty) {
      nudge = evaluated.first;
    } else {
      // Demo data (e.g. Instagram 42/60 min) is below 80%: force the "near"
      // threshold so there is always a real mascot notification to show.
      final used = limit.todayMinutes ??
          (matched.app == null ? 0 : (todayMinutesByApp[matched.app!] ?? 0));
      nudge = buildNudge(
        goal: matched,
        threshold: NudgeThreshold.near,
        usedMinutes: used,
        now: now,
        appLabels: appLabels,
        allGoals: data.goals,
        doneActivityGoalIds: doneActivityGoalIds,
      );
    }

    await NotificationService.instance.requestPermission();
    await NotificationService.instance.showNudge(nudge);
  }

  Widget _barRow({
    required String title,
    required String value,
    required double fraction,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              Text(value),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: fraction, minHeight: 8, color: color),
        ],
      ),
    );
  }

  /// One row per day, oldest first. A day without data is shown as such, not as 0.
  List<Widget> _dayRows(List<ScreenTimeEntry> entries, DateTime today) {
    final totals = <DateTime, int>{};
    for (final entry in entries) {
      final day = dayOnly(entry.date);
      totals[day] = (totals[day] ?? 0) + entry.minutes;
    }
    return [
      for (var ago = 6; ago >= 0; ago--)
        _dayRow(
          DateTime(today.year, today.month, today.day - ago),
          totals,
          isToday: ago == 0,
        ),
    ];
  }

  Widget _dayRow(DateTime day, Map<DateTime, int> totals,
      {required bool isToday}) {
    final total = totals[day];
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(isToday ? 'Azi, până acum' : dateToJson(day)),
      trailing: Text(total == null ? 'fără date' : prettyMinutes(total)),
    );
  }
}
