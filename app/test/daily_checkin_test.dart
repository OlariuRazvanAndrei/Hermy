import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_app/config.dart';
import 'package:hermes_app/services/daily_checkin_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';

void main() {
  group('romaniaTimeToUtc', () {
    test('winter: Romania is UTC+2', () {
      expect(romaniaTimeToUtc(DateTime(2026, 12, 12), 20, 0),
          DateTime.utc(2026, 12, 12, 18));
    });

    test('summer: Romania is UTC+3', () {
      expect(romaniaTimeToUtc(DateTime(2026, 7, 10), 20, 30),
          DateTime.utc(2026, 7, 10, 17, 30));
    });

    test('early morning lands on the right Romanian day', () {
      final utc = romaniaTimeToUtc(DateTime(2026, 12, 12), 1, 0);
      expect(utc, DateTime.utc(2026, 12, 11, 23));
      expect(romaniaDay(utc), DateTime(2026, 12, 12));
    });
  });

  group('upcomingReminderTimes', () {
    // 2026-12-12 15:00 in Romania.
    final afternoon = DateTime.utc(2026, 12, 12, 13);

    test('today is first when the hour is still ahead', () {
      final times = upcomingReminderTimes(
          now: afternoon, hour: 20, minute: 0, count: 7);
      expect(times, hasLength(7));
      expect(times.first, DateTime.utc(2026, 12, 12, 18));
      expect(times.last, DateTime.utc(2026, 12, 18, 18));
    });

    test('today is skipped once the check-in is done', () {
      final times = upcomingReminderTimes(
          now: afternoon, hour: 20, minute: 0, count: 7, skipToday: true);
      expect(times.first, DateTime.utc(2026, 12, 13, 18));
      expect(times, hasLength(7));
    });

    test('today is skipped when the hour has passed', () {
      final times = upcomingReminderTimes(
          now: afternoon, hour: 9, minute: 0, count: 2);
      expect(times, [DateTime.utc(2026, 12, 13, 7), DateTime.utc(2026, 12, 14, 7)]);
    });

    test('crosses the switch to winter time without shifting the hour', () {
      // Clocks go back on 2026-10-25.
      final times = upcomingReminderTimes(
          now: DateTime.utc(2026, 10, 24, 6), hour: 20, minute: 0, count: 2);
      expect(times, [DateTime.utc(2026, 10, 24, 17), DateTime.utc(2026, 10, 25, 18)]);
    });
  });

  group('reminder messages', () {
    test('come from the mascot and stay the same for one day', () {
      final day = DateTime(2026, 12, 12);
      final message = reminderMessageFor(day);
      expect(message.title, startsWith('$kMascotName: '));
      expect(reminderMessageFor(day), message);
    });

    test('change from one day to the next', () {
      final titles = {
        for (var d = 1; d <= 7; d++) reminderMessageFor(DateTime(2026, 12, d)).title,
      };
      expect(titles, hasLength(7));
    });
  });

  test('ReminderSettings shows the time with two digits', () {
    expect(const ReminderSettings(hour: 8, minute: 5).timeLabel, '08:05');
  });
}
