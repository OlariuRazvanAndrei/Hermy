import 'dart:math';

import '../models/goal.dart';
import '../models/json_utils.dart';
import 'screen_time_service.dart' show romaniaDay, romaniaHour;

/// Limit thresholds that can trigger a mascot nudge.
enum NudgeThreshold {
  /// Reached at least 80% (and under 100%) of the daily limit.
  near,

  /// Reached at least 100% of the daily limit.
  exceeded,
}

/// One nudge ready to be shown as a local notification.
class Nudge {
  final String goalId;
  final String app;
  final NudgeThreshold threshold;

  /// Dedup key persisted in storage: `"goalId|threshold|yyyy-MM-dd"` (Romania day).
  final String sentKey;
  final String title;
  final String body;
  final int notificationId;

  const Nudge({
    required this.goalId,
    required this.app,
    required this.threshold,
    required this.sentKey,
    required this.title,
    required this.body,
    required this.notificationId,
  });
}

/// Quiet hours in Romania: no nudges between 23:00 (inclusive) and 08:00 (exclusive).
bool isQuietHour(DateTime now) {
  final hour = romaniaHour(now);
  return hour >= 23 || hour < 8;
}

/// Builds the deduplication key for a goal, threshold, and Romania calendar day.
String nudgeSentKey(
  String goalId,
  NudgeThreshold threshold,
  DateTime romaniaDate,
) =>
    '$goalId|${threshold.name}|${dateToJson(romaniaDate)}';

/// Pure rule engine: inspects today's screen time against `screen_limit` goals
/// and returns the nudges that should be sent right now.
///
/// - Only `GoalType.screenLimit` goals with a non-empty `app` and `minutes > 0`.
/// - No nudges during Romania quiet hours (23:00–08:00), unless [ignoreQuietHours].
/// - At least 80% triggers [NudgeThreshold.near]; at least 100% triggers
///   [NudgeThreshold.exceeded] (only the higher threshold fires if jumped straight to 100%).
/// - At most one nudge per goal, threshold, and Romania calendar day, tracked via [alreadySent].
/// - Days/apps with no recorded usage in [todayMinutesByApp] produce no nudge.
List<Nudge> evaluateNudges({
  required List<Goal> goals,
  required Map<String, int> todayMinutesByApp,
  required Set<String> alreadySent,
  required DateTime now,
  Map<String, String> appLabels = const {},
  Set<String> doneActivityGoalIds = const {},
  bool ignoreQuietHours = false,
  bool ignoreAlreadySent = false,
}) {
  if (!ignoreQuietHours && isQuietHour(now)) return const [];

  final today = romaniaDay(now);
  final alternative = _pickAlternative(goals, doneActivityGoalIds);
  final nudges = <Nudge>[];

  for (final goal in goals) {
    if (!goal.isScreenLimit) continue;
    final app = goal.app?.trim();
    if (app == null || app.isEmpty || goal.minutes <= 0) continue;

    final used = todayMinutesByApp[app];
    if (used == null || used <= 0) continue;

    final NudgeThreshold? threshold;
    if (used >= goal.minutes) {
      threshold = NudgeThreshold.exceeded;
    } else if (used * 100 >= goal.minutes * 80) {
      threshold = NudgeThreshold.near;
    } else {
      threshold = null;
    }
    if (threshold == null) continue;

    final goalId = (goal.id != null && goal.id!.isNotEmpty) ? goal.id! : app;
    final key = nudgeSentKey(goalId, threshold, today);
    if (!ignoreAlreadySent && alreadySent.contains(key)) continue;

    nudges.add(buildNudge(
      goal: goal,
      threshold: threshold,
      usedMinutes: used,
      now: now,
      appLabels: appLabels,
      alternative: alternative,
    ));
  }

  return nudges;
}

/// Builds a mascot nudge message for a single `screen_limit` goal and threshold.
/// Pure and reusable (also used by hidden demo tools to preview a nudge on demand).
Nudge buildNudge({
  required Goal goal,
  required NudgeThreshold threshold,
  required int usedMinutes,
  required DateTime now,
  Map<String, String> appLabels = const {},
  String? alternative,
  List<Goal> allGoals = const [],
  Set<String> doneActivityGoalIds = const {},
}) {
  final app = goal.app?.trim() ?? '';
  final goalId = (goal.id != null && goal.id!.isNotEmpty) ? goal.id! : app;
  final today = romaniaDay(now);
  final appName = appDisplayName(app, appLabels: appLabels, fallback: goal.title);
  final alt =
      alternative ?? _pickAlternative(allGoals, doneActivityGoalIds);

  final String title;
  final String body;
  switch (threshold) {
    case NudgeThreshold.near:
      final remaining = max(1, goal.minutes - usedMinutes);
      title = 'Aproape de limită pe $appName';
      body = remaining == 1
          ? 'Mai ai 1 min pe $appName azi. Hai să-l lăsăm pe mâine?'
          : 'Mai ai $remaining min pe $appName azi. Hai să le lăsăm pe mâine?';
    case NudgeThreshold.exceeded:
      title = 'Pauză de la $appName?';
      body = usedMinutes > goal.minutes
          ? 'Ai trecut de ${goal.minutes} min pe $appName. Ce zici de $alt în loc?'
          : 'Ai ajuns la ${goal.minutes} min pe $appName. Ce zici de $alt în loc?';
  }

  return Nudge(
    goalId: goalId,
    app: app,
    threshold: threshold,
    sentKey: nudgeSentKey(goalId, threshold, today),
    title: title,
    body: body,
    notificationId: _stableNotificationId('$goalId|${threshold.name}'),
  );
}

/// Picks the first unticked `activity` goal title, or falls back to "o plimbare".
String _pickAlternative(List<Goal> goals, Set<String> doneActivityGoalIds) {
  for (final g in goals) {
    if (!g.isActivity) continue;
    if (g.id != null && doneActivityGoalIds.contains(g.id)) continue;
    final title = g.title.trim();
    if (title.isNotEmpty) return title;
  }
  return 'o plimbare';
}

const _knownAppNames = <String, String>{
  'com.instagram.android': 'Instagram',
  'com.zhiliaoapp.musically': 'TikTok',
  'com.google.android.youtube': 'YouTube',
  'com.whatsapp': 'WhatsApp',
  'com.android.chrome': 'Chrome',
  'com.facebook.katana': 'Facebook',
  'com.reddit.frontpage': 'Reddit',
  'com.twitter.android': 'X',
};

/// Resolves a readable app name from runtime labels, known packages, or fallback.
String appDisplayName(
  String app, {
  Map<String, String> appLabels = const {},
  String? fallback,
}) {
  final label = appLabels[app]?.trim();
  if (label != null && label.isNotEmpty) return label;
  final known = _knownAppNames[app];
  if (known != null) return known;
  final fb = fallback?.trim();
  if (fb != null && fb.isNotEmpty) return fb;
  return app;
}

/// Deterministic positive 31-bit ID (safe across isolates unlike String.hashCode).
int _stableNotificationId(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}
