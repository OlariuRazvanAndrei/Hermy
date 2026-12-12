import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../config.dart';
import '../models/goal.dart';
import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/nudge_rules.dart';
import '../services/scroll_timer_service.dart';
import '../services/screen_time_service.dart';
import '../theme.dart';
import '../widgets/demo_label.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/hermes_motion.dart';
import '../widgets/hermes_refresh.dart';
import '../widgets/loading_view.dart';
import '../widgets/nature_decor.dart';
import '../widgets/screen_time_chart.dart';
import '../widgets/scroll_timer_card.dart';
import '../widgets/usage_access_view.dart';

/// Screen time: today and the time reclaimed, 7-day trend with baseline,
/// limits, and top apps. Limits and metrics come from `/stats`; this screen
/// only displays them.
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
    // Turns the anti-scroll timer back on after a phone restart, with the
    // current screen_limit apps.
    ScrollTimerService.instance.restoreIfEnabled(goals);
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
    final tokens = HermesTokens.of(context);
    return Scaffold(
      body: Column(
        children: [
          NaturePageHeader(
            title: 'Screen time',
            subtitle: 'Unde s-a dus timpul tău pe ecran',
            trailing: HermesRefreshButton(
              onRefresh: _sync,
              color: tokens.ink,
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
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
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = data.stats;
    final today = romaniaDay(ApiService.instance.now());
    final todayEntries =
        data.entries.where((e) => dayOnly(e.date) == today).toList()
          ..sort((a, b) => b.minutes.compareTo(a.minutes));
    final topApps = todayEntries.take(5).toList();
    final limits = stats.goals.where((g) => g.limitMinutes != null).toList();
    final isDemo = ApiService.instance.screenTimeIsSimulated;

    return HermesRefreshIndicator(
      onRefresh: _sync,
      child: HermesContentWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            HermesSpace.m,
            HermesSpace.xs,
            HermesSpace.m,
            HermesSpace.xl,
          ),
          children: [
            if (isDemo || _access == UsageAccess.denied) _sourceBanner(isDemo),
            if (_syncFailed)
              Padding(
                padding: const EdgeInsets.only(bottom: HermesSpace.m),
                child: Card(
                  margin: EdgeInsets.zero,
                  color: tokens.danger.withValues(alpha: isDark ? 0.18 : 0.11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(HermesRadius.card),
                    side: BorderSide(
                      color: tokens.danger.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(HermesSpace.m),
                    child: Row(
                      children: [
                        PhosphorIcon(
                          PhosphorIconsDuotone.warningCircle,
                          color: tokens.danger,
                          size: 20,
                          duotoneSecondaryOpacity: 0.25,
                        ),
                        const SizedBox(width: HermesSpace.s + 2),
                        Expanded(
                          child: Text(
                            'Nu am putut actualiza datele de pe telefon. '
                            'Apasă pe reîmprospătare.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: tokens.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            _summaryHeader(stats),
            _sectionTitle('Limite'),
            limits.isEmpty
                ? const EmptyView(
                    compact: true,
                    icon: PhosphorIconsDuotone.hourglassMedium,
                    title: 'Nu ai nicio limită setată.',
                    message:
                        'Adaugă o limită din Goluri sau cere-i lui $kMascotName una în Chat.',
                  )
                : Card(
                    margin: EdgeInsets.zero,
                    color: tokens.secondarySurface,
                    child: Padding(
                      padding: const EdgeInsets.all(HermesSpace.m + 2),
                      child: Column(
                        children: [
                          for (var i = 0; i < limits.length; i++) ...[
                            _limitRow(limits[i], data),
                            if (i < limits.length - 1)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: HermesSpace.s + 4,
                                ),
                                child: Divider(),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
            _sectionTitle('Timp recâștigat, ultimele 7 zile'),
            // Single staggered plant growth animation (~600 ms) lives inside
            // ScreenTimeWeekChart itself.
            ScreenTimeWeekChart(
              entries: data.entries,
              today: today,
              baselineMinutes: stats.baselineMinutes,
            ),
            _sectionTitle('Top aplicații azi'),
            topApps.isEmpty
                ? const EmptyView(
                    compact: true,
                    icon: PhosphorIconsDuotone.squaresFour,
                    title: 'Încă nu sunt date pentru azi.',
                    message:
                        'Datele apar aici după ce telefonul sincronizează utilizarea.',
                  )
                : Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(HermesSpace.m + 2),
                      child: Column(
                        children: [
                          for (var i = 0; i < topApps.length; i++) ...[
                            _barRow(
                              title: topApps[i].displayName,
                              value: prettyMinutes(topApps[i].minutes),
                              fraction:
                                  topApps[i].minutes / topApps.first.minutes,
                              color: i == 0 ? tokens.accentStrong : tokens.sand,
                            ),
                            if (i < topApps.length - 1)
                              const SizedBox(height: HermesSpace.m - 2),
                          ],
                        ],
                      ),
                    ),
                  ),
            if (ScrollTimerService.instance.isSupported) ...[
              _sectionTitle('Cronometru anti-scroll'),
              ScrollTimerCard(goals: data.goals),
            ],
          ],
        ),
      ),
    );
  }

  /// Typographic summary directly on the warm background (no card or border).
  /// Today's screen time and reclaimed time are kept strictly separate.
  Widget _summaryHeader(Stats stats) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final todayText = prettyMinutes(stats.screenTimeTodayMinutes);
    final hasBaseline = stats.baselineMinutes > 0;
    final baselineText = prettyMinutes(stats.baselineMinutes);
    final reclaimedText = prettyMinutes(stats.reclaimedMinutes);

    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      color: tokens.mutedInk,
      height: 1.4,
    );
    final reclaimedStyle = headline(size: 19).copyWith(
      color: tokens.accentStrong,
      height: 1.3,
    );

    final Widget sentence;
    if (!hasBaseline) {
      sentence = Text(
        'Încă strângem primele zile ca să calculăm media ta.',
        style: bodyStyle,
      );
    } else if (stats.reclaimedMinutes > 0) {
      sentence = Text.rich(
        TextSpan(
          style: bodyStyle,
          children: [
            TextSpan(text: 'Față de media ta de $baselineText, ai recâștigat '),
            TextSpan(text: reclaimedText, style: reclaimedStyle),
          ],
        ),
      );
    } else {
      sentence = Text(
        'Față de media ta de $baselineText, nu ai recâștigat timp azi.',
        style: bodyStyle,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(
        top: HermesSpace.xs,
        bottom: HermesSpace.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: HermesSpace.s + 2,
            runSpacing: HermesSpace.xs,
            children: [
              Text(
                todayText,
                style: headline(size: 56).copyWith(
                  color: tokens.ink,
                  height: 1.0,
                  letterSpacing: -1.5,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  'pe ecran azi',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.mutedInk,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: HermesSpace.s),
          sentence,
        ],
      ),
    );
  }

  /// "Date demo" while the numbers are simulated, and a way to turn on the
  /// real measurement while access is missing (with the real backend too).
  Widget _sourceBanner(bool isDemo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: HermesSpace.m - 2),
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

  Widget _sectionTitle(String text) {
    final tokens = HermesTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: HermesSpace.l,
        bottom: HermesSpace.m - 4,
      ),
      child: Text(
        text,
        style: headline(size: 21).copyWith(color: tokens.ink),
      ),
    );
  }

  Widget _limitRow(GoalProgress limit, _ScreenData data) {
    final tokens = HermesTokens.of(context);
    final used = limit.todayMinutes;
    final exceeded = used != null && !limit.doneToday;
    final row = _barRow(
      title: limit.title,
      value: used == null
          ? 'fără date azi'
          : '$used din ${limit.limitMinutes} min',
      fraction: (limit.percent / 100).clamp(0.0, 1.0),
      color: exceeded
          ? tokens.danger
          : limit.doneToday
              ? tokens.success
              : tokens.accentStrong,
      valueColor: exceeded ? tokens.danger : tokens.mutedInk,
      onSecondarySurface: true,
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
    Color? valueColor,
    bool onSecondarySurface = false,
  }) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final trackColor = onSecondarySurface
        ? tokens.surface.withValues(alpha: isDark ? 0.45 : 0.72)
        : tokens.sand.withValues(alpha: isDark ? 0.22 : 0.48);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: HermesSpace.s),
            Text(
              value,
              style: textTheme.bodySmall?.copyWith(
                color: valueColor ?? tokens.mutedInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: HermesSpace.s),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 8,
            color: color ?? tokens.accentStrong,
            backgroundColor: trackColor,
          ),
        ),
      ],
    );
  }
}
