import 'json_utils.dart';

/// Mirrors the `checkins` table. Only `activity` goals get check-ins;
/// `screen_limit` goals are verified automatically from screen time.
class Checkin {
  final String? id;
  final String goalId;
  final DateTime date;
  final bool done;
  final String? note;

  /// What the mascot answered for this check-in (filled in by the backend).
  final String? aiReply;

  const Checkin({
    this.id,
    required this.goalId,
    required this.date,
    required this.done,
    this.note,
    this.aiReply,
  });

  factory Checkin.fromJson(Map<String, dynamic> json) => Checkin(
        id: json['id']?.toString(),
        goalId: json['goal_id']?.toString() ?? '',
        date: dateFromJsonOrNull(json['date']) ?? DateTime.now(),
        done: json['done'] as bool? ?? false,
        note: json['note'] as String?,
        aiReply: json['ai_reply'] as String?,
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'goal_id': goalId,
        'date': dateToJson(date),
        'done': done,
        'note': note,
        'ai_reply': aiReply,
      };
}
