import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../config.dart';
import '../models/goal.dart';
import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import 'notification_service.dart';
import 'nudge_rules.dart';
import 'screen_time_service.dart';

const String _cachedGoalsPrefsKey = 'nudge_cached_goals';

/// Saves the latest goals locally so the background WorkManager isolate can
/// evaluate `screen_limit` nudges (and suggest an `activity` alternative)
/// without making network calls.
Future<void> cacheGoalsForNudges(List<Goal> goals) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final encoded = goals.map((g) => jsonEncode(g.toJson())).toList();
    await prefs.setStringList(_cachedGoalsPrefsKey, encoded);
  } on MissingPluginException {
    // Safe no-op in unit tests without SharedPreferences mock.
  } on PlatformException {
    // Pigeon channel unavailable in tests.
  } on Error {
    // Pure Dart tests without Flutter binding initialized.
  }
}

/// Loads goals previously saved by [cacheGoalsForNudges].
Future<List<Goal>> loadCachedGoalsForNudges() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getStringList(_cachedGoalsPrefsKey);
    if (encoded == null || encoded.isEmpty) return const [];
    final goals = <Goal>[];
    for (final raw in encoded) {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        goals.add(Goal.fromJson(decoded));
      }
    }
    return goals;
  } on MissingPluginException {
    return const [];
  } on PlatformException {
    return const [];
  } on Error {
    return const [];
  } on FormatException {
    return const [];
  }
}

/// Top-level WorkManager entry point (runs in a background Dart isolate).
@pragma('vm:entry-point')
void nudgeCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != NudgeBackgroundService.periodicTaskName) return true;
    try {
      await NudgeBackgroundService.runBackgroundCheck();
    } catch (e) {
      debugPrint('Background nudge check failed: $e');
    }
    return true;
  });
}

/// Registers and executes the periodic 15-minute Android WorkManager task that
/// checks today's screen time against locally cached `screen_limit` goals.
class NudgeBackgroundService {
  NudgeBackgroundService._();

  static const String periodicTaskUniqueName = 'hermes_nudge_check_periodic';
  static const String periodicTaskName = 'hermesNudgeCheck';

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Initializes WorkManager and schedules the 15-minute periodic nudge check.
  /// Disabled in demo mode so real phone usage never triggers demo alerts.
  static Future<void> register() async {
    if (kDemoMode || !_isAndroid) return;
    try {
      await Workmanager().initialize(nudgeCallbackDispatcher);
      await Workmanager().registerPeriodicTask(
        periodicTaskUniqueName,
        periodicTaskName,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException catch (e) {
      debugPrint('WorkManager registration failed: $e');
    } on Error {
      // Safe no-op when native plugin is not registered.
    }
  }

  /// Background worker body: reads today's screen time and cached goals, then
  /// evaluates and sends any new mascot nudges.
  static Future<List<Nudge>> runBackgroundCheck({
    DateTime? now,
    Future<List<ScreenTimeEntry>> Function()? readTodayEntries,
  }) async {
    if (kDemoMode) return const [];

    final List<ScreenTimeEntry> entries;
    if (readTodayEntries != null) {
      entries = await readTodayEntries();
    } else {
      final access = await ScreenTimeService.instance.checkAccess();
      if (access != UsageAccess.granted) return const [];
      entries = await ScreenTimeService.instance.readLastDays(days: 1);
    }

    final instant = now ?? DateTime.now();
    final today = romaniaDay(instant);
    final todayMinutesByApp = <String, int>{};
    final appLabels = <String, String>{};
    for (final e in entries) {
      if (dayOnly(e.date) != today) continue;
      todayMinutesByApp[e.app] = (todayMinutesByApp[e.app] ?? 0) + e.minutes;
      if (e.appLabel != null && e.appLabel!.trim().isNotEmpty) {
        appLabels[e.app] = e.appLabel!;
      }
    }
    if (todayMinutesByApp.isEmpty) return const [];

    final goals = await loadCachedGoalsForNudges();
    if (goals.isEmpty) return const [];

    final alreadySent = await NotificationService.instance.loadAlreadySent();
    final nudges = evaluateNudges(
      goals: goals,
      todayMinutesByApp: todayMinutesByApp,
      alreadySent: alreadySent,
      now: instant,
      appLabels: appLabels,
    );
    if (nudges.isEmpty) return const [];

    await NotificationService.instance.init();
    for (final nudge in nudges) {
      await NotificationService.instance.showNudge(nudge);
    }
    await NotificationService.instance.markSent(
      nudges.map((n) => n.sentKey),
      now: instant,
    );
    return nudges;
  }
}
