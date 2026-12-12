import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/services/nudge_rules.dart';

const _instagram = 'com.instagram.android';
const _tiktok = 'com.zhiliaoapp.musically';

Goal _limitGoal({
  String id = '3',
  String title = 'Max 60 min Instagram',
  int minutes = 60,
  String? app = _instagram,
}) =>
    Goal(
      id: id,
      title: title,
      type: GoalType.screenLimit,
      minutes: minutes,
      app: app,
      target: 7,
      unit: 'zile',
      startDate: DateTime(2026, 7, 1),
    );

Goal _activityGoal({
  String id = '2',
  String title = 'Citit',
  int minutes = 20,
}) =>
    Goal(
      id: id,
      title: title,
      type: GoalType.activity,
      minutes: minutes,
      target: 7,
      unit: 'zile',
      startDate: DateTime(2026, 7, 1),
    );

void main() {
  // 2026-07-10 14:00 Romania (UTC+3 in summer -> 11:00 UTC).
  final afternoon = DateTime.utc(2026, 7, 10, 11, 0);

  group('evaluateNudges', () {
    test('below 80% produces no nudge', () {
      final nudges = evaluateNudges(
        goals: [_limitGoal(minutes: 60), _activityGoal()],
        todayMinutesByApp: const {_instagram: 47},
        alreadySent: const {},
        now: afternoon,
      );
      expect(nudges, isEmpty);
    });

    test('80% triggers near nudge with remaining minutes', () {
      final nudges = evaluateNudges(
        goals: [_limitGoal(minutes: 60), _activityGoal()],
        todayMinutesByApp: const {_instagram: 48}, // exact 80%
        alreadySent: const {},
        now: afternoon,
      );
      expect(nudges, hasLength(1));
      final nudge = nudges.single;
      expect(nudge.goalId, '3');
      expect(nudge.threshold, NudgeThreshold.near);
      expect(nudge.sentKey, '3|near|2026-07-10');
      expect(nudge.body, contains('12 min'));
      expect(nudge.body, contains('Instagram'));
    });

    test('100% and above triggers exceeded nudge with unticked activity alternative',
        () {
      final goals = [
        _activityGoal(id: '1', title: 'Sală', minutes: 60),
        _activityGoal(id: '2', title: 'Citit', minutes: 20),
        _limitGoal(id: '3', minutes: 60),
      ];

      // Exact 100%
      final atLimit = evaluateNudges(
        goals: goals,
        todayMinutesByApp: const {_instagram: 60},
        alreadySent: const {},
        now: afternoon,
        doneActivityGoalIds: const {'1'}, // Sală ticked, Citit still open
      );
      expect(atLimit, hasLength(1));
      expect(atLimit.single.threshold, NudgeThreshold.exceeded);
      expect(atLimit.single.sentKey, '3|exceeded|2026-07-10');
      expect(atLimit.single.body, contains('60 min'));
      expect(atLimit.single.body, contains('Instagram'));
      expect(atLimit.single.body, contains('Citit'));

      // Over 100%, all activities ticked -> falls back to "o plimbare"
      final overLimit = evaluateNudges(
        goals: goals,
        todayMinutesByApp: const {_instagram: 65},
        alreadySent: const {},
        now: afternoon,
        doneActivityGoalIds: const {'1', '2'},
      );
      expect(overLimit, hasLength(1));
      expect(overLimit.single.threshold, NudgeThreshold.exceeded);
      expect(overLimit.single.body, contains('Ai trecut de 60 min'));
      expect(overLimit.single.body, contains('o plimbare'));
    });

    test('does not repeat the same goal and threshold on the same day', () {
      final first = evaluateNudges(
        goals: [_limitGoal()],
        todayMinutesByApp: const {_instagram: 50},
        alreadySent: const {},
        now: afternoon,
      );
      expect(first, hasLength(1));

      final sent = {first.single.sentKey};
      final second = evaluateNudges(
        goals: [_limitGoal()],
        todayMinutesByApp: const {_instagram: 55},
        alreadySent: sent,
        now: afternoon.add(const Duration(minutes: 30)),
      );
      expect(second, isEmpty);

      // Crossing into 100% on the same day still sends the exceeded nudge.
      final third = evaluateNudges(
        goals: [_limitGoal()],
        todayMinutesByApp: const {_instagram: 62},
        alreadySent: sent,
        now: afternoon.add(const Duration(hours: 1)),
      );
      expect(third, hasLength(1));
      expect(third.single.threshold, NudgeThreshold.exceeded);
    });

    test('resets on the next Romania calendar day (even when UTC is still previous day)',
        () {
      // 2026-07-10 21:05 UTC = 2026-07-11 00:05 Romania (quiet),
      // so test 2026-07-11 08:05 Romania = 2026-07-11 05:05 UTC.
      final nextMorning = DateTime.utc(2026, 7, 11, 5, 5);
      final nudges = evaluateNudges(
        goals: [_limitGoal()],
        todayMinutesByApp: const {_instagram: 50},
        alreadySent: const {'3|near|2026-07-10'},
        now: nextMorning,
      );
      expect(nudges, hasLength(1));
      expect(nudges.single.sentKey, '3|near|2026-07-11');

      // Also verify Romania day boundary right after midnight (with quiet hours ignored):
      // 2026-12-11 22:05 UTC = 2026-12-12 00:05 Romania (winter UTC+2).
      final winterAfterMidnight = DateTime.utc(2026, 12, 11, 22, 5);
      final afterMidnight = evaluateNudges(
        goals: [_limitGoal()],
        todayMinutesByApp: const {_instagram: 50},
        alreadySent: const {'3|near|2026-12-11'},
        now: winterAfterMidnight,
        ignoreQuietHours: true,
      );
      expect(afterMidnight, hasLength(1));
      expect(afterMidnight.single.sentKey, '3|near|2026-12-12');
    });

    test('quiet hours in Romania (23:00–08:00) suppress all nudges', () {
      // Summer (UTC+3):
      final at2259 = DateTime.utc(2026, 7, 10, 19, 59); // 22:59 RO -> allowed
      final at2300 = DateTime.utc(2026, 7, 10, 20, 0); // 23:00 RO -> quiet
      final at0300 = DateTime.utc(2026, 7, 11, 0, 0); // 03:00 RO -> quiet
      final at0759 = DateTime.utc(2026, 7, 11, 4, 59); // 07:59 RO -> quiet
      final at0800 = DateTime.utc(2026, 7, 11, 5, 0); // 08:00 RO -> allowed

      List<Nudge> runAt(DateTime t) => evaluateNudges(
            goals: [_limitGoal()],
            todayMinutesByApp: const {_instagram: 65},
            alreadySent: const {},
            now: t,
          );

      expect(runAt(at2259), hasLength(1));
      expect(runAt(at2300), isEmpty);
      expect(runAt(at0300), isEmpty);
      expect(runAt(at0759), isEmpty);
      expect(runAt(at0800), hasLength(1));
    });

    test('day with no data for the app produces nothing', () {
      final nudges = evaluateNudges(
        goals: [_limitGoal(app: _instagram)],
        todayMinutesByApp: const {_tiktok: 120},
        alreadySent: const {},
        now: afternoon,
      );
      expect(nudges, isEmpty);

      final emptyDay = evaluateNudges(
        goals: [_limitGoal(app: _instagram)],
        todayMinutesByApp: const {},
        alreadySent: const {},
        now: afternoon,
      );
      expect(emptyDay, isEmpty);
    });

    test('ignores activity goals and screen_limit goals without app', () {
      final nudges = evaluateNudges(
        goals: [
          _activityGoal(),
          _limitGoal(id: '4', app: null),
          _limitGoal(id: '5', app: '   '),
          _limitGoal(id: '6', minutes: 0),
        ],
        todayMinutesByApp: const {_instagram: 90},
        alreadySent: const {},
        now: afternoon,
      );
      expect(nudges, isEmpty);
    });
  });
}
