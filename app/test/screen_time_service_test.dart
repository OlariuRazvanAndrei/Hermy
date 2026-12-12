import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/screens/screen_time_screen.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:hermes_app/widgets/usage_access_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:usage_stats/usage_stats.dart';

const instagram = 'com.instagram.android';
const chrome = 'com.android.chrome';
const resumed = 1, paused = 2, screenOn = 15, screenOff = 16;
const shutdown = 26, startup = 27;

/// Event at a UTC ISO time. Romania is UTC+3 in summer, UTC+2 in winter.
EventUsageInfo ev(String utc, int type, [String app = 'android', String? cls]) =>
    EventUsageInfo(
      eventType: '$type',
      timeStamp: '${DateTime.parse('${utc}Z').millisecondsSinceEpoch}',
      packageName: app,
      className: cls,
    );

/// `2026-07-10 com.app` -> minutes
Map<String, int> run(List<EventUsageInfo> events, String nowUtc,
        {int days = 7}) =>
    {
      for (final e in aggregateEvents(events,
          now: DateTime.parse('${nowUtc}Z'), days: days))
        '${e.date.toString().substring(0, 10)} ${e.app}': e.minutes,
    };

void main() {
  group('aggregateEvents', () {
    test('no events, no entries', () {
      expect(run([], '2026-07-10T12:00:00'), isEmpty);
    });

    test('a new app ends the previous one, and the open one runs until now', () {
      expect(
        run([
          ev('2026-07-10T10:00:00', resumed, instagram),
          ev('2026-07-10T10:10:00', resumed, chrome),
          ev('2026-07-10T10:12:00', paused, instagram),
        ], '2026-07-10T10:30:00'),
        {'2026-07-10 $instagram': 10, '2026-07-10 $chrome': 20},
      );
    });

    test('late pause of the old activity does not end the session', () {
      expect(
        run([
          ev('2026-07-10T10:00:00', resumed, instagram, 'Feed'),
          ev('2026-07-10T10:05:00', resumed, instagram, 'Profile'),
          ev('2026-07-10T10:05:01', paused, instagram, 'Feed'),
          ev('2026-07-10T10:20:00', paused, instagram, 'Profile'),
        ], '2026-07-10T12:00:00'),
        {'2026-07-10 $instagram': 20},
      );
    });

    test('screen off ends the session', () {
      expect(
        run([
          ev('2026-07-10T10:00:00', resumed, instagram),
          ev('2026-07-10T10:15:00', screenOff),
          ev('2026-07-10T11:00:00', screenOn),
        ], '2026-07-10T12:00:00'),
        {'2026-07-10 $instagram': 15},
      );
    });

    test('an app resumed while the screen is off counts from screen on', () {
      expect(
        run([
          ev('2026-07-10T10:00:00', screenOff),
          ev('2026-07-10T10:10:00', resumed, instagram),
          ev('2026-07-10T10:30:00', screenOn),
          ev('2026-07-10T10:35:00', paused, instagram),
        ], '2026-07-10T12:00:00'),
        {'2026-07-10 $instagram': 5},
      );
    });

    test('shutdown, or a restart without one, ends the session', () {
      expect(
        run([
          ev('2026-07-10T06:00:00', resumed, instagram),
          ev('2026-07-10T06:10:00', shutdown),
          ev('2026-07-10T07:00:00', startup),
          ev('2026-07-10T07:10:00', resumed, chrome),
          ev('2026-07-10T07:15:00', 7, chrome),
          ev('2026-07-10T11:00:00', startup),
        ], '2026-07-10T12:00:00'),
        {'2026-07-10 $instagram': 10, '2026-07-10 $chrome': 5},
      );
    });

    test('splits at midnight in Romania, summer and winter', () {
      expect(
        run([
          ev('2026-07-08T10:00:00', screenOn),
          ev('2026-07-09T20:50:00', resumed, instagram), // 23:50
          ev('2026-07-09T21:20:00', paused, instagram), // 00:20
        ], '2026-07-10T12:00:00'),
        {'2026-07-09 $instagram': 10, '2026-07-10 $instagram': 20},
      );
      expect(
        run([
          ev('2026-01-08T10:00:00', screenOn),
          ev('2026-01-09T21:50:00', resumed, instagram), // 23:50
          ev('2026-01-09T22:20:00', paused, instagram), // 00:20
        ], '2026-01-10T12:00:00'),
        {'2026-01-09 $instagram': 10, '2026-01-10 $instagram': 20},
      );
    });

    test('clock-change days last 23 and 25 hours', () {
      final spring = run(
        [ev('2026-03-28T10:00:00', resumed, chrome)],
        '2026-03-30T10:00:00',
      );
      expect(spring['2026-03-29 $chrome'], 23 * 60);
      final autumn = run(
        [ev('2026-10-24T10:00:00', resumed, chrome)],
        '2026-10-26T10:00:00',
      );
      expect(autumn['2026-10-25 $chrome'], 25 * 60);
    });

    test('launcher and System UI end a session but are not counted', () {
      expect(
        run([
          ev('2026-07-10T10:00:00', resumed, instagram),
          ev('2026-07-10T10:10:00', resumed, 'com.sec.android.app.launcher'),
          ev('2026-07-10T10:20:00', resumed, 'com.android.systemui'),
          ev('2026-07-10T10:30:00', resumed, 'com.miui.home'),
        ], '2026-07-10T11:00:00'),
        {'2026-07-10 $instagram': 10},
      );
    });

    test('drops the incomplete first day and days out of range', () {
      List<EventUsageInfo> use(String day) => [
            ev('${day}T10:00:00', resumed, instagram),
            ev('${day}T10:10:00', paused, instagram),
          ];
      final events = [
        ...use('2026-07-07'),
        ...use('2026-07-08'),
        ...use('2026-07-10'),
      ];
      expect(run(events, '2026-07-10T12:00:00'),
          {'2026-07-08 $instagram': 10, '2026-07-10 $instagram': 10});
      expect(run(events, '2026-07-10T12:00:00', days: 2),
          {'2026-07-10 $instagram': 10});
    });
  });

  // One test on purpose: ApiService is a singleton and the order matters.
  testWidgets('permission -> demo data -> real data', (tester) async {
    const channel = MethodChannel('usage_stats');
    var granted = false;
    var queries = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      switch (call.method) {
        case 'isUsagePermission':
          return granted;
        case 'queryEvents':
          queries++;
          return <Map<String, String>>[];
      }
      return null;
    });
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await tester.pumpWidget(const MaterialApp(home: ScreenTimeScreen()));
    await settle();
    expect(find.byType(UsageAccessView), findsOneWidget);

    await tester.ensureVisible(find.text('Nu acum'));
    await tester.tap(find.text('Nu acum'));
    await settle();
    expect(find.text('Date demo'), findsOneWidget);
    expect(find.text('42 din 60 min'), findsOneWidget);
    // Mean of the six simulated days before today is 246; today is 159.
    // Shown both in the top reclaimed card and under today's plant.
    expect(find.text('1h 27m'), findsAtLeastNWidgets(1));

    // The user grants access in settings and comes back.
    granted = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle();
    expect(queries, 1, reason: 'the upload must not trigger another sync');
    expect(find.text('Date demo'), findsNothing);
    expect(find.text('fără date azi'), findsOneWidget);

    // Limits on measured data: no entry for the app = 0 min, no data = unknown.
    final today = romaniaDay(DateTime.now());
    DateTime ago(int n) => DateTime(today.year, today.month, today.day - n);
    final api = ApiService.instance;
    final upload = api.uploadScreenTime([
      ScreenTimeEntry(date: ago(4), app: instagram, minutes: 100),
      ScreenTimeEntry(date: ago(3), app: instagram, minutes: 60),
      // ago(2): no data
      ScreenTimeEntry(date: ago(1), app: chrome, minutes: 80),
      ScreenTimeEntry(date: today, app: chrome, minutes: 30),
    ]);
    await settle();
    await upload;
    final pendingStats = api.getStats();
    await settle();
    final stats = await pendingStats;
    expect(stats.baselineMinutes, 80);
    expect(stats.reclaimedMinutes, 50);
    final limit =
        stats.goals.firstWhere((g) => g.type == GoalType.screenLimit);
    expect(limit.todayMinutes, 0);
    expect(limit.doneToday, isTrue);
    expect(limit.streakDays, 3);
    expect(find.text('0 din 60 min'), findsOneWidget);
  });
}
