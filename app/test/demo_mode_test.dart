import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hermes_app/models/checkin.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/models/stats.dart';
import 'package:hermes_app/screens/chat_screen.dart';
import 'package:hermes_app/screens/home_screen.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/demo_data.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:hermes_app/widgets/mascot_view.dart';

void main() {
  group('demo data', () {
    final now = DateTime(2026, 7, 10, 14);
    final data = buildDemoData(now);
    final today = romaniaDay(now);
    DateTime ago(int n) => DateTime(today.year, today.month, today.day - n);

    int total(int daysAgo) => data.screenTime
        .where((e) => e.date == ago(daysAgo))
        .fold(0, (a, e) => a + e.minutes);

    test('14 days of screen time with realistic apps and labels', () {
      final days = data.screenTime.map((e) => e.date).toSet();
      expect(days.length, 14);
      expect(days.reduce((a, b) => a.isBefore(b) ? a : b), ago(13));
      expect(days.reduce((a, b) => a.isAfter(b) ? a : b), today);
      expect(data.screenTime.map((e) => e.appLabel).toSet(),
          {'Instagram', 'TikTok', 'YouTube', 'WhatsApp', 'Chrome'});
      expect(data.screenTime.every((e) => e.minutes > 0), isTrue);
    });

    test('about 5h in the first 6 days, then down to about 3h today', () {
      final baseline =
          [for (var i = 13; i >= 8; i--) total(i)].reduce((a, b) => a + b) / 6;
      expect(baseline, closeTo(300, 5));
      expect(total(0), closeTo(180, 5));
      for (var i = 7; i >= 1; i--) {
        expect(total(i - 1), lessThan(total(i)), reason: 'must go down');
      }
    });

    test('goals: gym, reading, Instagram limit', () {
      expect(data.goals.map((g) => g.title),
          ['Sală', 'Citit', 'Max 60 min Instagram']);
      expect(data.goals[0].type, GoalType.activity);
      expect(data.goals[0].minutes, 60);
      expect(data.goals[1].type, GoalType.activity);
      expect(data.goals[1].minutes, 20);
      expect(data.goals[2].type, GoalType.screenLimit);
      expect(data.goals[2].app, 'com.instagram.android');
      expect(data.goals[2].minutes, 60);
    });

    test('check-ins: ~70% gym, ~80% reading, some notes and mascot replies', () {
      double rate(String goalId, int days) =>
          data.checkins.where((c) => c.goalId == goalId && c.done).length / days;
      expect(rate('1', 14), closeTo(0.7, 0.05));
      expect(rate('2', 13), closeTo(0.8, 0.05));
      expect(data.checkins.where((c) => c.note != null), isNotEmpty);
      expect(data.checkins.where((c) => c.aiReply != null), isNotEmpty);
    });
  });

  group('ApiService in demo mode', () {
    test('stats follow the rules: baseline, reclaimed, invested, streaks',
        () async {
      final api = ApiService.create(demo: true);
      final stats = await api.getStats();
      // Mean of the first 6 days with data, today excluded.
      expect(stats.baselineMinutes, 300);
      expect(stats.screenTimeTodayMinutes, 180);
      expect(stats.reclaimedMinutes, 120);
      // Declared time: only today's ticked activity (gym, 60 min). Separate
      // metric: it is not added to the reclaimed time.
      expect(stats.investedMinutes, 60);

      GoalProgress byTitle(String title) =>
          stats.goals.firstWhere((g) => g.title == title);
      expect(byTitle('Citit').streakDays, 5);
      expect(byTitle('Citit').doneToday, isFalse);
      expect(byTitle('Sală').doneToday, isTrue);
      final limit = byTitle('Max 60 min Instagram');
      expect(limit.todayMinutes, 42);
      expect(limit.doneToday, isTrue);
      expect(limit.streakDays, 4);
      expect(stats.streakDays, 6);
    });

    test('activity percent = done check-ins since start / target', () async {
      final api = ApiService.create(demo: true);
      GoalProgress byTitle(Stats s, String t) =>
          s.goals.firstWhere((g) => g.title == t);

      final before = await api.getStats();
      expect(byTitle(before, 'Sală').percent, 62); // 10 / 16
      expect(byTitle(before, 'Citit').percent, 40); // 10 / 25

      await api.addCheckin(Checkin(
        goalId: '2',
        date: romaniaDay(DateTime.now()),
        done: true,
      ));
      final after = await api.getStats();
      expect(byTitle(after, 'Citit').percent, 44); // 11 / 25
      expect(byTitle(after, 'Sală').percent, 62);
    });

    test('a real upload never replaces the demo data', () async {
      final api = ApiService.create(demo: true);
      final before = (await api.getScreenTime(days: 14)).length;
      await api.uploadScreenTime([
        ScreenTimeEntry(
            date: romaniaDay(DateTime.now()), app: 'com.example', minutes: 5),
      ]);
      final after = await api.getScreenTime(days: 14);
      expect(after.length, before);
      expect(after.any((e) => e.app == 'com.example'), isFalse);
      expect(api.screenTimeIsSimulated, isTrue);
      expect(api.isSimulated, isTrue);
    });

    test('screen time sync does nothing and does not ask for permission',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('usage_stats');
      var calls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls++;
        return null;
      });
      final service = ScreenTimeService.instance;
      final previous = service.demo;
      service.demo = true;
      addTearDown(() => service.demo = previous);
      expect(await service.sync(), UsageAccess.unsupported);
      expect(calls, 0);
      expect(service.hasUploaded, isFalse);
    });
  });

  group('mascot state', () {
    MascotState mood({
      int total = 2,
      int done = 0,
      bool limitsOk = true,
      int today = 100,
      int baseline = 300,
      int hour = 14,
    }) =>
        mascotMoodFor(
          activitiesTotal: total,
          activitiesDone: done,
          limitsRespected: limitsOk,
          hasDataToday: true,
          todayMinutes: today,
          baselineMinutes: baseline,
          romaniaHour: hour,
        );

    test('every state is reachable', () {
      expect(mood(done: 2), MascotState.excited);
      expect(mood(done: 1), MascotState.happy);
      expect(mood(done: 2, limitsOk: false), MascotState.happy);
      expect(mood(done: 0, today: 100), MascotState.neutral);
      expect(mood(done: 0, today: 400), MascotState.sad);
      expect(mood(done: 0, hour: 23), MascotState.sleepy);
      expect(mood(done: 1, hour: 23), MascotState.happy);
      expect(mood(done: 0, hour: 22), MascotState.neutral);
    });

    test('demo: happy at start, excited once Citit is ticked', () async {
      final api = ApiService.create(demo: true);
      final before = await api.getStats();
      expect(before.mascotState, MascotState.happy);
      final version = api.dataVersion.value;

      await api.addCheckin(Checkin(
        goalId: '2',
        date: romaniaDay(DateTime.now()),
        done: true,
      ));
      expect(api.dataVersion.value, greaterThan(version),
          reason: 'screens reload on this');
      final after = await api.getStats();
      expect(after.mascotState, MascotState.excited);
      expect(after.investedMinutes, 80); // 60 gym + 20 reading
      expect(after.reclaimedMinutes, 120); // separate metric, not added
    });

    test(
        'demo after midnight (UTC is yesterday): Sala done, Citit open -> happy, ticking only Citit -> excited',
        () async {
      // 00:15 Romania winter (22:15 UTC prev day) and 00:15 summer (21:15 UTC prev day).
      for (final instant in [
        DateTime.utc(2026, 12, 11, 22, 15),
        DateTime.utc(2026, 4, 17, 21, 15),
      ]) {
        final api = ApiService.create(demo: true, clock: () => instant);
        GoalProgress byTitle(Stats s, String t) =>
            s.goals.firstWhere((g) => g.title == t);

        final start = await api.getStats();
        expect(byTitle(start, 'Sală').doneToday, isTrue);
        expect(byTitle(start, 'Citit').doneToday, isFalse);
        expect(start.mascotState, MascotState.happy);

        // Tick ONLY Citit (using Romania day, as GoalsScreen does).
        await api.addCheckin(Checkin(
          goalId: '2',
          date: romaniaDay(instant),
          done: true,
        ));
        final after = await api.getStats();
        expect(byTitle(after, 'Sală').doneToday, isTrue);
        expect(byTitle(after, 'Citit').doneToday, isTrue);
        expect(after.mascotState, MascotState.excited);
      }
    });

    test(
        'demo crossing midnight while open: Sala stays done today, ticking only Citit -> excited',
        () async {
      // App starts at 23:55 Romania time, then clock rolls past midnight to 00:05.
      var now = DateTime.utc(2026, 12, 11, 21, 55); // 23:55 Romania (UTC+2)
      final api = ApiService.create(demo: true, clock: () => now);
      GoalProgress byTitle(Stats s, String t) =>
          s.goals.firstWhere((g) => g.title == t);

      expect((await api.getStats()).mascotState, MascotState.happy);

      now = DateTime.utc(2026, 12, 11, 22, 5); // 00:05 Romania next day
      final afterMidnight = await api.getStats();
      expect(byTitle(afterMidnight, 'Sală').doneToday, isTrue);
      expect(byTitle(afterMidnight, 'Citit').doneToday, isFalse);
      expect(afterMidnight.screenTimeTodayMinutes, 180);
      expect(afterMidnight.reclaimedMinutes, 120);
      expect(afterMidnight.mascotState, MascotState.happy);

      // Tick ONLY Citit on the new day.
      await api.addCheckin(Checkin(
        goalId: '2',
        date: romaniaDay(now),
        done: true,
      ));
      final done = await api.getStats();
      expect(byTitle(done, 'Sală').doneToday, isTrue);
      expect(byTitle(done, 'Citit').doneToday, isTrue);
      expect(done.mascotState, MascotState.excited);
    });

    test('demo: the check-in in chat ticks Citit too', () async {
      final api = ApiService.create(demo: true);
      expect((await api.getStats()).mascotState, MascotState.happy);

      final ask = await api.sendChatMessage('Check-in acum');
      expect(ask.reply, contains('Citit'));
      final answer = await api.sendChatMessage('Da, am citit');
      expect(answer.reply, contains('Gata'));

      final stats = await api.getStats();
      expect(stats.mascotState, MascotState.excited);
      expect(stats.investedMinutes, 80);
    });

    test('demo: answering "nu" in the check-in keeps the mascot happy',
        () async {
      final api = ApiService.create(demo: true);
      await api.sendChatMessage('Check-in acum');
      await api.sendChatMessage('Nu, am uitat');
      expect((await api.getStats()).mascotState, MascotState.happy);
    });

    testWidgets('Home shows the new state right after a check-in',
        (tester) async {
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await settle();
      // Mock (non-demo): Citit is ticked today, Sala is not.
      expect(mascotIn(MascotState.happy), findsOneWidget);

      final api = ApiService.instance;
      final goals = api.getGoals();
      await settle();
      final gym = (await goals).firstWhere((g) => g.isActivity && g.id == '1');
      final saved = api.addCheckin(Checkin(
        goalId: gym.id!,
        date: romaniaDay(DateTime.now()),
        done: true,
      ));
      await settle();
      await saved;
      await settle();
      expect(mascotIn(MascotState.excited), findsOneWidget);
      expect(mascotIn(MascotState.happy), findsNothing);

      // Put the shared mock back as it was for the tests that follow.
      final undo = api.addCheckin(Checkin(
        goalId: gym.id!,
        date: romaniaDay(DateTime.now()),
        done: false,
      ));
      await settle();
      await undo;
      await settle();
    });
  });

  group('hidden check-in', () {
    testWidgets('long press on the mascot calls onCheckinNow', (tester) async {
      var calls = 0;
      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(onCheckinNow: () => calls++),
      ));
      await tester.pump(const Duration(seconds: 1));
      // Debug builds (and tests) have the hidden tools on.
      expect(kDebugMode, isTrue);
      expect(find.text('Date demo'), findsOneWidget);

      await tester.longPress(find.byType(MascotView));
      expect(calls, 1);
    });

    testWidgets('a check-in request starts the check-in in the chat',
        (tester) async {
      final requests = ValueNotifier(0);
      await tester.pumpWidget(MaterialApp(
        home: ChatScreen(checkinRequests: requests),
      ));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Check-in acum'), findsNothing);

      requests.value++;
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Check-in acum'), findsOneWidget);
      expect(find.textContaining('Hai la check-in'), findsOneWidget);
    });
  });
}

/// The mascot is drawn, not an emoji: find it by the state it shows.
Finder mascotIn(MascotState state) => find.byWidgetPredicate(
    (widget) => widget is MascotView && widget.state == state);
