import 'json_utils.dart';

/// Mirrors the `screen_time` table: minutes spent in one app on one day.
/// Measured on the phone (Android usage access), then sent to the backend.
class ScreenTimeEntry {
  final String? userId;
  final DateTime date;

  /// Android package name, ex: `com.instagram.android`.
  final String app;
  final int minutes;

  /// Human readable name, ex: `Instagram`. Null when the phone can't resolve it.
  final String? appLabel;

  const ScreenTimeEntry({
    this.userId,
    required this.date,
    required this.app,
    required this.minutes,
    this.appLabel,
  });

  /// Falls back to the last part of the package name (`com.instagram.android` -> `android`
  /// is useless, so we take the one before it when possible).
  String get displayName {
    if (appLabel != null && appLabel!.isNotEmpty) return appLabel!;
    final parts = app.split('.');
    if (parts.length >= 2) return parts[1];
    return app;
  }

  factory ScreenTimeEntry.fromJson(Map<String, dynamic> json) => ScreenTimeEntry(
        userId: json['user_id']?.toString(),
        date: dateFromJsonOrNull(json['date']) ?? DateTime.now(),
        app: json['app'] as String? ?? '',
        minutes: intFromJson(json['minutes']),
        appLabel: json['app_label'] as String?,
      );

  Map<String, dynamic> toJson() => {
        if (userId != null) 'user_id': userId,
        'date': dateToJson(date),
        'app': app,
        'minutes': minutes,
        if (appLabel != null) 'app_label': appLabel,
      };
}
