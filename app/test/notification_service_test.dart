import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/services/nudge_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      NotificationService.instance.onShowForTest = null;
    });

    tearDown(() {
      NotificationService.instance.onShowForTest = null;
    });

    test('showNudge forwards title, body, id and nudges channel', () async {
      final shown = <Map<String, Object>>[];
      NotificationService.instance.onShowForTest = ({
        required int id,
        required String title,
        required String body,
        required String channelId,
      }) async {
        shown.add({
          'id': id,
          'title': title,
          'body': body,
          'channelId': channelId,
        });
      };

      final goal = Goal(
        id: '3',
        title: 'Max 60 min Instagram',
        type: GoalType.screenLimit,
        minutes: 60,
        app: 'com.instagram.android',
        target: 7,
        unit: 'zile',
        startDate: DateTime(2026, 7, 1),
      );
      final nudge = buildNudge(
        goal: goal,
        threshold: NudgeThreshold.near,
        usedMinutes: 50,
        now: DateTime.utc(2026, 7, 10, 11, 0),
      );

      await NotificationService.instance.showNudge(nudge);

      expect(shown, hasLength(1));
      expect(shown.single['id'], nudge.notificationId);
      expect(shown.single['title'], nudge.title);
      expect(shown.single['body'], nudge.body);
      expect(shown.single['channelId'], NotificationService.nudgesChannelId);
    });

    test('generic show allows custom channel for other features (R2 #6)',
        () async {
      String? capturedChannel;
      String? capturedTitle;
      NotificationService.instance.onShowForTest = ({
        required int id,
        required String title,
        required String body,
        required String channelId,
      }) async {
        capturedChannel = channelId;
        capturedTitle = title;
      };

      await NotificationService.instance.show(
        id: 42,
        title: 'Check-in de seară',
        body: 'Ai 30 de secunde să povestim cum a fost azi?',
        channelId: 'daily_checkin',
        channelName: 'Check-in zilnic',
      );

      expect(capturedChannel, 'daily_checkin');
      expect(capturedTitle, 'Check-in de seară');
    });

    test('persists alreadySent keys and prunes previous Romania days', () async {
      final service = NotificationService.instance;
      final day1 = DateTime.utc(2026, 7, 10, 11, 0); // 2026-07-10 RO
      final day2 = DateTime.utc(2026, 7, 11, 11, 0); // 2026-07-11 RO

      expect(await service.loadAlreadySent(), isEmpty);

      await service.markSent(['3|near|2026-07-10'], now: day1);
      expect(await service.loadAlreadySent(), {'3|near|2026-07-10'});

      await service.markSent(['3|exceeded|2026-07-10'], now: day1);
      expect(
        await service.loadAlreadySent(),
        {'3|near|2026-07-10', '3|exceeded|2026-07-10'},
      );

      // Next day: old keys are pruned when saving a new key.
      await service.markSent(['3|near|2026-07-11'], now: day2);
      expect(await service.loadAlreadySent(), {'3|near|2026-07-11'});
    });
  });
}
