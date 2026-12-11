import 'goal.dart';
import 'json_utils.dart';
import 'mascot_state.dart';

/// Per-goal progress, computed by the backend (`/stats`). The app only displays it.
class GoalProgress {
  final String goalId;
  final String title;
  final GoalType type;

  /// 0..100, how much of the goal's target is done.
  final int percent;

  /// How many days in a row the goal was respected.
  final int streakDays;

  /// `activity`: ticked today. `screen_limit`: still under the limit today.
  final bool doneToday;

  /// `screen_limit` only: minutes spent today in that app, and the limit.
  final int? todayMinutes;
  final int? limitMinutes;

  const GoalProgress({
    required this.goalId,
    required this.title,
    required this.type,
    required this.percent,
    required this.streakDays,
    required this.doneToday,
    this.todayMinutes,
    this.limitMinutes,
  });

  factory GoalProgress.fromJson(Map<String, dynamic> json) => GoalProgress(
        goalId: json['goal_id']?.toString() ?? '',
        title: json['title'] as String? ?? '',
        type: GoalType.fromWire(json['type']),
        percent: intFromJson(json['percent']),
        streakDays: intFromJson(json['streak_days']),
        doneToday: json['done_today'] as bool? ?? false,
        todayMinutes:
            json['today_minutes'] == null ? null : intFromJson(json['today_minutes']),
        limitMinutes:
            json['limit_minutes'] == null ? null : intFromJson(json['limit_minutes']),
      );

  Map<String, dynamic> toJson() => {
        'goal_id': goalId,
        'title': title,
        'type': type.wire,
        'percent': percent,
        'streak_days': streakDays,
        'done_today': doneToday,
        'today_minutes': todayMinutes,
        'limit_minutes': limitMinutes,
      };
}

/// Everything the home screen needs, computed by the backend (`/stats`).
///
/// [reclaimedMinutes] and [investedMinutes] are two different metrics and are
/// never added together (see AGENTS.md):
/// - reclaimed = baseline screen time - today's screen time (min 0), measured by the phone;
/// - invested  = sum of the minutes of the ticked `activity` goals, declared by the user.
class Stats {
  final MascotState mascotState;

  /// Short line the mascot says on the home screen.
  final String mascotMessage;

  /// Days in a row with at least one goal respected.
  final int streakDays;

  final int screenTimeTodayMinutes;

  /// Average screen time of the first days, used as a reference.
  final int baselineMinutes;

  final int reclaimedMinutes;
  final int investedMinutes;

  final List<GoalProgress> goals;

  const Stats({
    required this.mascotState,
    required this.mascotMessage,
    required this.streakDays,
    required this.screenTimeTodayMinutes,
    required this.baselineMinutes,
    required this.reclaimedMinutes,
    required this.investedMinutes,
    required this.goals,
  });

  factory Stats.fromJson(Map<String, dynamic> json) => Stats(
        mascotState: MascotState.fromWire(json['mascot_state']),
        mascotMessage: json['mascot_message'] as String? ?? '',
        streakDays: intFromJson(json['streak_days']),
        screenTimeTodayMinutes: intFromJson(json['screen_time_today_minutes']),
        baselineMinutes: intFromJson(json['baseline_minutes']),
        reclaimedMinutes: intFromJson(json['reclaimed_minutes']),
        investedMinutes: intFromJson(json['invested_minutes']),
        goals: (json['goals'] as List<dynamic>? ?? [])
            .map((e) => GoalProgress.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'mascot_state': mascotState.wire,
        'mascot_message': mascotMessage,
        'streak_days': streakDays,
        'screen_time_today_minutes': screenTimeTodayMinutes,
        'baseline_minutes': baselineMinutes,
        'reclaimed_minutes': reclaimedMinutes,
        'invested_minutes': investedMinutes,
        'goals': goals.map((g) => g.toJson()).toList(),
      };
}
