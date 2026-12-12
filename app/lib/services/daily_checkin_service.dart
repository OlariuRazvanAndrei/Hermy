import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../models/json_utils.dart';
import 'notification_service.dart';
import 'screen_time_service.dart' show romaniaDay, romaniaHour;

/// When the daily reminder rings. Saved on the phone, not in the backend:
/// it's a setting of this device, like the notification permission.
class ReminderSettings {
  const ReminderSettings({
    this.enabled = true,
    this.hour = 20,
    this.minute = 0,
  });

  final bool enabled;

  /// Romania time, whatever the phone's time zone (like the rest of the app).
  final int hour;
  final int minute;

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) =>
      ReminderSettings(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  /// `20:05`
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// The daily "come check in" notification from the mascot (#6). Tapping it
/// opens the chat and starts the check-in (see `RootNavigation` in main.dart).
///
/// We schedule the next [daysAhead] days one by one instead of one repeating
/// notification, so every day the mascot says something different, and today
/// can be skipped once the check-in is done.
class DailyCheckinService {
  DailyCheckinService._();

  static final DailyCheckinService instance = DailyCheckinService._();

  static const String payload = 'daily_checkin';
  static const String channelId = 'daily_checkin';
  static const String channelName = 'Check-in zilnic';
  static const String channelDescription =
      'Un mesaj pe zi de la mascotă pentru check-in-ul de sub un minut.';

  static const int daysAhead = 7;

  /// Ids 7000..7006, one per scheduled day. Nudges use hashed ids, so a
  /// collision is practically impossible.
  static const int _firstNotificationId = 7000;

  static const _enabledKey = 'daily_checkin_enabled';
  static const _hourKey = 'daily_checkin_hour';
  static const _minuteKey = 'daily_checkin_minute';

  /// Remembered so that changing the time doesn't need to reload `/stats`.
  bool _doneToday = false;

  Future<ReminderSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const defaults = ReminderSettings();
      return ReminderSettings(
        enabled: prefs.getBool(_enabledKey) ?? defaults.enabled,
        hour: prefs.getInt(_hourKey) ?? defaults.hour,
        minute: prefs.getInt(_minuteKey) ?? defaults.minute,
      );
    } on MissingPluginException {
      return const ReminderSettings();
    }
  }

  /// Saves the settings and schedules the reminders again with them.
  Future<void> saveSettings(ReminderSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, settings.enabled);
      await prefs.setInt(_hourKey, settings.hour);
      await prefs.setInt(_minuteKey, settings.minute);
    } on MissingPluginException {
      // Tests without a SharedPreferences mock.
    }
    await reschedule(doneToday: _doneToday);
  }

  /// Call when the app starts and after every check-in. [doneToday] = every
  /// activity goal is ticked today, so today's reminder would only nag.
  Future<void> reschedule({required bool doneToday, DateTime? now}) async {
    _doneToday = doneToday;
    final settings = await loadSettings();
    for (var i = 0; i < daysAhead; i++) {
      await NotificationService.instance.cancel(_firstNotificationId + i);
    }
    if (!settings.enabled) return;
    final times = upcomingReminderTimes(
      now: now ?? DateTime.now(),
      hour: settings.hour,
      minute: settings.minute,
      count: daysAhead,
      skipToday: doneToday,
    );
    for (var i = 0; i < times.length; i++) {
      final message = reminderMessageFor(romaniaDay(times[i]));
      await NotificationService.instance.scheduleAt(
        id: _firstNotificationId + i,
        at: times[i],
        title: message.title,
        body: message.body,
        channelId: channelId,
        channelName: channelName,
        channelDescription: channelDescription,
        payload: payload,
      );
    }
  }

  /// Laborator: the real scheduled path (alarm while the app is closed), but
  /// [after] from now instead of at the chosen hour.
  Future<DateTime> scheduleTestIn(Duration after) async {
    final at = DateTime.now().add(after);
    final message = reminderMessageFor(romaniaDay(at));
    await NotificationService.instance.requestPermission();
    await NotificationService.instance.scheduleAt(
      id: _firstNotificationId + daysAhead + 1,
      at: at,
      title: message.title,
      body: message.body,
      channelId: channelId,
      channelName: channelName,
      channelDescription: channelDescription,
      payload: payload,
    );
    return at;
  }

  /// Hidden demo tool: today's reminder right now, to show the flow
  /// notification → chat → check-in without waiting for the evening.
  Future<void> showNow() async {
    final message = reminderMessageFor(romaniaDay(DateTime.now()));
    await NotificationService.instance.requestPermission();
    await NotificationService.instance.show(
      id: _firstNotificationId + daysAhead,
      title: message.title,
      body: message.body,
      channelId: channelId,
      channelName: channelName,
      channelDescription: channelDescription,
      payload: payload,
    );
  }
}

/// The next [count] reminder moments, as UTC instants. [hour]:[minute] is
/// Romania time. Today is included only if that moment is still ahead and
/// [skipToday] is false.
List<DateTime> upcomingReminderTimes({
  required DateTime now,
  required int hour,
  required int minute,
  required int count,
  bool skipToday = false,
}) {
  final today = romaniaDay(now);
  final times = <DateTime>[];
  for (var offset = 0; times.length < count; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final at = romaniaTimeToUtc(day, hour, minute);
    if (offset == 0 && (skipToday || !at.isAfter(now.toUtc()))) continue;
    times.add(at);
  }
  return times;
}

/// The UTC instant when it is [hour]:[minute] on [day] in Romania.
/// Romania is UTC+2 in winter and UTC+3 in summer: we try both and keep the
/// one that lands on the right Romanian day and hour.
DateTime romaniaTimeToUtc(DateTime day, int hour, int minute) {
  for (final offset in const [3, 2]) {
    final candidate = DateTime.utc(day.year, day.month, day.day, hour, minute)
        .subtract(Duration(hours: offset));
    if (romaniaDay(candidate) == dayOnly(day) && romaniaHour(candidate) == hour) {
      return candidate;
    }
  }
  // Only during the clock change night, for an hour that doesn't exist.
  return DateTime.utc(day.year, day.month, day.day, hour, minute)
      .subtract(const Duration(hours: 2));
}

typedef ReminderMessage = ({String title, String body});

/// Different text each day, so it reads like the mascot, not like an alarm.
const _reminderMessages = <ReminderMessage>[
  (title: 'Cum a fost azi?', body: 'Check-in de 30 de secunde, apoi telefonul jos. Promit.'),
  (title: 'Te-am așteptat!', body: 'Hai să bifăm ce ai făcut azi. Durează sub un minut.'),
  (title: 'Bate palma!', body: 'Spune-mi ce ai făcut azi în loc de scroll.'),
  (title: 'Check-in de seară', body: 'Un minut cu mine, apoi o seară fără ecran?'),
  (title: 'Mi-a fost dor de tine', body: 'Hai să vedem cât timp ți-ai luat înapoi azi.'),
  (title: 'Știu că ai făcut ceva bun azi', body: 'Hai să-l bifăm împreună.'),
  (title: 'E ora noastră!', body: 'Check-in rapid și gata, înapoi la viața reală.'),
];

/// The message for one Romanian [day]: same day, same text.
ReminderMessage reminderMessageFor(DateTime day) {
  final dayNumber =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
  final message = _reminderMessages[dayNumber % _reminderMessages.length];
  return (title: '$kMascotName: ${message.title}', body: message.body);
}
