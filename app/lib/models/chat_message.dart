import 'goal.dart';
import 'mascot_state.dart';

/// One line in the chat with the mascot.
class ChatMessage {
  final bool fromUser;
  final String text;
  final DateTime sentAt;

  /// Mascot state for the bubble; null for the user's own messages.
  final MascotState? mascotState;

  const ChatMessage({
    required this.fromUser,
    required this.text,
    required this.sentAt,
    this.mascotState,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        fromUser: json['from_user'] as bool? ?? false,
        text: json['text'] as String? ?? '',
        sentAt: DateTime.tryParse(json['sent_at'] as String? ?? '') ?? DateTime.now(),
        mascotState:
            json['mascot_state'] == null ? null : MascotState.fromWire(json['mascot_state']),
      );

  Map<String, dynamic> toJson() => {
        'from_user': fromUser,
        'text': text,
        'sent_at': sentAt.toIso8601String(),
        if (mascotState != null) 'mascot_state': mascotState!.wire,
      };
}

/// The backend's answer to a chat message. The AI never writes to the database
/// directly: it calls the same functions as `/goals` and `/checkin`, and the
/// backend tells us here what actually changed, so the UI can refresh.
class ChatReply {
  final String reply;
  final MascotState mascotState;

  /// Goals created or edited by the mascot during this message.
  final List<Goal> changedGoals;

  /// True if the mascot ticked a check-in for the user.
  final bool checkinCreated;

  const ChatReply({
    required this.reply,
    required this.mascotState,
    this.changedGoals = const [],
    this.checkinCreated = false,
  });

  factory ChatReply.fromJson(Map<String, dynamic> json) => ChatReply(
        reply: json['reply'] as String? ?? '',
        mascotState: MascotState.fromWire(json['mascot_state']),
        changedGoals: (json['changed_goals'] as List<dynamic>? ?? [])
            .map((e) => Goal.fromJson(e as Map<String, dynamic>))
            .toList(),
        checkinCreated: json['checkin_created'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'reply': reply,
        'mascot_state': mascotState.wire,
        'changed_goals': changedGoals.map((g) => g.toJson()).toList(),
        'checkin_created': checkinCreated,
      };
}
