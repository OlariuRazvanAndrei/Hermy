import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:usage_stats/usage_stats.dart';

import '../config.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import 'api_service.dart';
import 'notification_service.dart';
import 'nudge_background_service.dart';
import 'nudge_rules.dart';

/// State of the Android "Usage access" permission.
/// [unsupported]: not running on Android (tests, desktop), nothing to ask for.
enum UsageAccess { granted, denied, unsupported }

/// Reads per-app screen time from Android and hands it to [ApiService].
/// Runs only while the app is open: no background work.
class ScreenTimeService {
  ScreenTimeService._();

  static final ScreenTimeService instance = ScreenTimeService._();

  final Map<String, String?> _labels = {};
  Future<UsageAccess>? _syncInFlight;

  /// True once a real measurement was uploaded in this session. Until then the
  /// mock ApiService still serves simulated numbers.
  bool get hasUploaded => _hasUploaded;
  bool _hasUploaded = false;

  /// Demo mode: no real sync at all, so the demo data stays untouched.
  /// Only tests change this.
  @visibleForTesting
  bool demo = kDemoMode;

  /// Clock used when evaluating nudges on sync. Overridden in tests.
  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  /// Replaces [ApiService.instance] in tests (e.g. one with the real backend).
  @visibleForTesting
  ApiService? apiOverride;

  ApiService get _api => apiOverride ?? ApiService.instance;

  Future<UsageAccess> checkAccess() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return UsageAccess.unsupported;
    }
    try {
      final granted = await UsageStats.checkUsagePermission();
      return granted == true ? UsageAccess.granted : UsageAccess.denied;
    } on MissingPluginException {
      return UsageAccess.unsupported;
    }
  }

  /// Opens the system "Usage access" screen. The result is not returned: check
  /// again when the app comes back to the foreground.
  Future<void> openSettings() => UsageStats.openUsageAccessSettings();

  /// Minutes per app per day for the last [days] days, today included.
  Future<List<ScreenTimeEntry>> readLastDays({int days = 7}) async {
    final now = DateTime.now();
    final today = romaniaDay(now);
    // One extra day: it tells us what was open at the first midnight we report,
    // and proves that the first reported day is complete.
    final from = _romaniaMidnight(today.year, today.month, today.day - days);
    final events = await UsageStats.queryEvents(from, now);
    final entries = aggregateEvents(events, now: now, days: days);

    await Future.wait(entries.map((e) => e.app).toSet().map(_resolveLabel));
    return [
      for (final e in entries)
        ScreenTimeEntry(
          date: e.date,
          app: e.app,
          minutes: e.minutes,
          appLabel: _labels[e.app],
        ),
    ];
  }

  /// Checks access, reads the phone and uploads. Does nothing without access.
  /// Overlapping calls (startup + resume) share the same run.
  Future<UsageAccess> sync() =>
      _syncInFlight ??= _sync().whenComplete(() => _syncInFlight = null);

  Future<UsageAccess> _sync() async {
    // Demo mode: don't even ask for the permission or read the phone.
    if (demo) return UsageAccess.unsupported;
    final access = await checkAccess();
    if (access != UsageAccess.granted) return access;
    final entries = await readLastDays();
    try {
      // Uploaded even when empty, so simulated data never passes as measured.
      // With the real backend this is POST /screen-time.
      await _api.uploadScreenTime(entries);
      _hasUploaded = true;
    } finally {
      // Nudges need only the phone's numbers: check them even when the
      // upload failed (no network, server asleep).
      await _checkNudgesAfterSync(entries);
    }
    return access;
  }

  /// Evaluates today's synced screen time against `screen_limit` goals and
  /// sends any new nudges. Failures are logged and never break screen time sync.
  Future<void> _checkNudgesAfterSync(List<ScreenTimeEntry> entries) async {
    try {
      await checkNudgesForEntries(entries, now: clock());
    } catch (e) {
      debugPrint('Nudge check failed: $e');
    }
  }

  /// Runs [evaluateNudges] for today's entries and sends any unsent nudges.
  @visibleForTesting
  Future<List<Nudge>> checkNudgesForEntries(
    List<ScreenTimeEntry> entries, {
    DateTime? now,
    ApiService? api,
  }) async {
    final instant = now ?? clock();
    final today = romaniaDay(instant);
    final todayMinutesByApp = <String, int>{};
    final appLabels = <String, String>{};
    for (final entry in entries) {
      if (dayOnly(entry.date) != today) continue;
      todayMinutesByApp[entry.app] =
          (todayMinutesByApp[entry.app] ?? 0) + entry.minutes;
      if (entry.appLabel != null && entry.appLabel!.trim().isNotEmpty) {
        appLabels[entry.app] = entry.appLabel!;
      }
    }
    if (todayMinutesByApp.isEmpty) return const [];

    final (goals, checkins) = await _goalsAndCheckins(api ?? _api);
    final alreadySent = await NotificationService.instance.loadAlreadySent();

    final doneActivityGoalIds = checkins
        .where((c) => c.done && dayOnly(c.date) == today)
        .map((c) => c.goalId)
        .toSet();

    final nudges = evaluateNudges(
      goals: goals,
      todayMinutesByApp: todayMinutesByApp,
      alreadySent: alreadySent,
      now: instant,
      appLabels: appLabels,
      doneActivityGoalIds: doneActivityGoalIds,
    );
    if (nudges.isEmpty) return const [];

    await NotificationService.instance.requestPermission();
    for (final nudge in nudges) {
      await NotificationService.instance.showNudge(nudge);
    }
    await NotificationService.instance.markSent(
      nudges.map((n) => n.sentKey),
      now: instant,
    );
    return nudges;
  }

  /// Goals and check-ins for the nudges. When the backend can't be reached,
  /// falls back to the goals saved at the last successful getGoals().
  Future<(List<Goal>, List<Checkin>)> _goalsAndCheckins(ApiService api) async {
    try {
      return await (api.getGoals(), api.getCheckins()).wait;
    } catch (e) {
      debugPrint('Nudges use the cached goals: $e');
      // Without check-ins a done activity may still be suggested: acceptable.
      return (await loadCachedGoalsForNudges(), const <Checkin>[]);
    }
  }

  Future<void> _resolveLabel(String app) async {
    if (_labels.containsKey(app)) return;
    try {
      _labels[app] = (await UsageStats.getAppInfo(app))?.appName;
    } on PlatformException {
      // No label: the UI falls back to the package name.
    }
  }
}

// ---------------------------------------------------------------- aggregation

// Android UsageEvents.Event constants.
const _activityResumed = 1;
const _activityPaused = 2;
const _screenInteractive = 15;
const _screenNonInteractive = 16;
const _keyguardHidden = 18;
const _deviceShutdown = 26;
const _deviceStartup = 27;

/// Home screens without "launcher" in their package name.
const _otherLaunchers = {'com.miui.home', 'com.sonymobile.home'};

/// The home screen and System UI are not "time spent in an app". They still end
/// the session of the previous app. Preinstalled apps (Chrome, YouTube) do count.
bool _isExcluded(String app) =>
    app == 'com.android.systemui' ||
    app.contains('launcher') ||
    _otherLaunchers.contains(app);

/// Turns raw usage events into minutes per app per day. Pure function.
///
/// - Only one app is in the foreground at a time: a new one ends the previous.
/// - Sessions end when the screen turns off and are split at midnight (Romania).
/// - Past days are returned only if the events start before that day does;
///   otherwise the day is incomplete and would look better than it was.
///   Today is always returned, as "so far".
List<ScreenTimeEntry> aggregateEvents(
  List<EventUsageInfo> events, {
  required DateTime now,
  int days = 7,
}) {
  final nowMs = now.millisecondsSinceEpoch;
  final sorted = events.where((e) {
    final ts = int.tryParse(e.timeStamp ?? '');
    return ts != null && ts <= nowMs;
  }).toList();
  if (sorted.isEmpty) return [];
  int timeOf(EventUsageInfo e) => int.parse(e.timeStamp!);
  // mergeSort is stable: events with the same timestamp keep Android's order.
  mergeSort(sorted, compare: (a, b) => timeOf(a).compareTo(timeOf(b)));

  final usedMs = <DateTime, Map<String, int>>{};
  String? app; // what is in the foreground
  String? activity;
  int? startMs; // null while the screen is off
  var screenOn = true;

  void close(int endMs) {
    if (app != null && startMs != null && !_isExcluded(app!)) {
      _addSession(usedMs, app!, startMs!, endMs);
    }
    app = null;
    activity = null;
    startMs = null;
  }

  var previousMs = timeOf(sorted.first);
  for (final event in sorted) {
    final ts = timeOf(event);
    switch (event.eventTypeValue) {
      case _activityResumed:
        close(ts);
        app = event.packageName;
        activity = event.className;
        startMs = screenOn ? ts : null;
      case _activityPaused:
        // When moving inside an app, the old activity may pause after the new
        // one resumed. That late pause must not end the session.
        if (event.packageName == app && event.className == activity) close(ts);
      case _screenNonInteractive:
        close(ts);
        screenOn = false;
      case _screenInteractive || _keyguardHidden:
        screenOn = true;
        if (app != null) startMs ??= ts;
      case _deviceShutdown:
        close(ts);
      case _deviceStartup:
        // Battery died without a shutdown event: stop at the last sign of life.
        close(previousMs);
        screenOn = true;
    }
    previousMs = ts;
  }
  close(nowMs); // still open right now

  final today = romaniaDay(now);
  final firstDay = DateTime(today.year, today.month, today.day - (days - 1));
  final firstEventMs = timeOf(sorted.first);
  final result = <ScreenTimeEntry>[];
  for (final day in usedMs.keys.toList()..sort()) {
    if (day.isBefore(firstDay)) continue;
    final dayStart = _romaniaMidnight(day.year, day.month, day.day);
    final complete = firstEventMs <= dayStart.millisecondsSinceEpoch;
    if (day != today && !complete) continue;
    usedMs[day]!.forEach((app, ms) {
      final minutes = (ms / Duration.millisecondsPerMinute).round();
      if (minutes > 0) {
        result.add(ScreenTimeEntry(date: day, app: app, minutes: minutes));
      }
    });
  }
  return result;
}

/// Adds one session, split at every midnight it crosses.
void _addSession(Map<DateTime, Map<String, int>> usedMs, String app,
    int startMs, int endMs) {
  var from = startMs;
  while (from < endMs) {
    final day = romaniaDay(DateTime.fromMillisecondsSinceEpoch(from));
    final midnight = _romaniaMidnight(day.year, day.month, day.day + 1);
    final to = min(endMs, midnight.millisecondsSinceEpoch);
    final perApp = usedMs.putIfAbsent(day, () => {});
    perApp[app] = (perApp[app] ?? 0) + (to - from);
    from = to;
  }
}

// --------------------------------------------------------------- Romanian time

/// The calendar day in Romania at [instant], whatever the phone's time zone.
/// Same shape as `dayOnly`, so the two can be compared.
DateTime romaniaDay(DateTime instant) {
  final utc = instant.toUtc();
  final local = utc.add(_romaniaOffset(utc));
  return DateTime(local.year, local.month, local.day);
}

/// The hour of the day (0-23) in Romania at [instant].
int romaniaHour(DateTime instant) {
  final utc = instant.toUtc();
  return utc.add(_romaniaOffset(utc)).hour;
}

/// The instant when the given day starts in Romania. [day] may overflow the month.
DateTime _romaniaMidnight(int year, int month, int day) {
  final asUtc = DateTime.utc(year, month, day);
  // Midnight is at 21:00 or 22:00 UTC the day before. The clock changes at
  // 01:00 UTC, so both candidates have the same offset.
  return asUtc
      .subtract(_romaniaOffset(asUtc.subtract(const Duration(hours: 2))));
}

/// EU rule: UTC+3 from the last Sunday of March to the last Sunday of October
/// (both at 01:00 UTC), UTC+2 otherwise.
Duration _romaniaOffset(DateTime utc) {
  DateTime lastSunday(int month) {
    final last = DateTime.utc(utc.year, month, 31, 1);
    return last.subtract(Duration(days: last.weekday % 7));
  }

  final summer = !utc.isBefore(lastSunday(3)) && utc.isBefore(lastSunday(10));
  return Duration(hours: summer ? 3 : 2);
}
