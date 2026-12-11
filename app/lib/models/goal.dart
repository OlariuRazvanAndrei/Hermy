import 'json_utils.dart';

/// The two kinds of goals. They are never mixed:
/// - [activity]: the user ticks it at check-in (chat or button), e.g. "gym 2h daily".
/// - [screenLimit]: checked automatically from screen time, e.g. "max 1h Instagram".
enum GoalType {
  activity,
  screenLimit;

  /// Value stored in Supabase (`goals.type`).
  String get wire => this == GoalType.activity ? 'activity' : 'screen_limit';

  static GoalType fromWire(dynamic value) {
    switch (value) {
      case 'screen_limit':
        return GoalType.screenLimit;
      case 'activity':
      default:
        return GoalType.activity;
    }
  }

  String get label =>
      this == GoalType.activity ? 'Activitate' : 'Limită de ecran';
}

/// Mirrors the `goals` table.
class Goal {
  final String? id;
  final String? userId;
  final String title;
  final GoalType type;

  /// For [GoalType.activity]: how many minutes the activity takes.
  /// For [GoalType.screenLimit]: the daily limit in minutes.
  final int minutes;

  /// Android package name, only for [GoalType.screenLimit] (ex: `com.instagram.android`).
  final String? app;

  /// How many times the goal should be done over its period.
  final int target;

  /// Unit of [target], ex: `zile`, `sesiuni`.
  final String unit;

  final DateTime startDate;
  final DateTime? endDate;

  const Goal({
    this.id,
    this.userId,
    required this.title,
    required this.type,
    required this.minutes,
    this.app,
    required this.target,
    required this.unit,
    required this.startDate,
    this.endDate,
  });

  bool get isScreenLimit => type == GoalType.screenLimit;
  bool get isActivity => type == GoalType.activity;

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
        id: json['id']?.toString(),
        userId: json['user_id']?.toString(),
        title: json['title'] as String? ?? '',
        type: GoalType.fromWire(json['type']),
        minutes: intFromJson(json['minutes']),
        app: json['app'] as String?,
        target: intFromJson(json['target'], fallback: 1),
        unit: json['unit'] as String? ?? 'zile',
        startDate: dateFromJsonOrNull(json['start_date']) ?? DateTime.now(),
        endDate: dateFromJsonOrNull(json['end_date']),
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (userId != null) 'user_id': userId,
        'title': title,
        'type': type.wire,
        'minutes': minutes,
        'app': app,
        'target': target,
        'unit': unit,
        'start_date': dateToJson(startDate),
        'end_date': dateToJsonOrNull(endDate),
      };

  Goal copyWith({
    String? id,
    String? userId,
    String? title,
    GoalType? type,
    int? minutes,
    String? app,
    int? target,
    String? unit,
    DateTime? startDate,
    DateTime? endDate,
  }) =>
      Goal(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        title: title ?? this.title,
        type: type ?? this.type,
        minutes: minutes ?? this.minutes,
        app: app ?? this.app,
        target: target ?? this.target,
        unit: unit ?? this.unit,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
      );
}
