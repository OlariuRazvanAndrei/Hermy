import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/services/nudge_background_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NudgeBackgroundService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      NotificationService.instance.onShowForTest = null;
    });

    tearDown(() {
      NotificationService.instance.onShowForTest = null;
    });

    test('getGoals caches goals locally and background check evaluates them',
        () async {
      final shown = <({int id, String title, String body})>[];
      NotificationService.instance.onShowForTest = ({
        required int id,
        required String title,
        required String body,
        required String channelId,
      }) async {
        shown.add((id: id, title: title, body: body));
      };

      final afternoon = DateTime.utc(2026, 7, 10, 11, 0); // 14:00 RO
      final today = romaniaDay(afternoon);

      // Simulate foreground getGoals() populating the local cache.
      final api = ApiService.create(demo: true, clock: () => afternoon);
      final goals = await api.getGoals();
      // Let the unawaited SharedPreferences write settle.
      await Future<void>.delayed(Duration.zero);
      final cached = await loadCachedGoalsForNudges();
      expect(cached.length, goals.length);

      // Background check runs with today's screen time -> sends nudge once.
      final nudges = await NudgeBackgroundService.runBackgroundCheck(
        now: afternoon,
        readTodayEntries: () async => [
          ScreenTimeEntry(
            date: today,
            app: 'com.instagram.android',
            appLabel: 'Instagram',
            minutes: 50,
          ),
        ],
      );
      expect(nudges, hasLength(1));
      expect(shown, hasLength(1));
      expect(shown.single.body, contains('10 min'));

      // Second run on the same day does not duplicate.
      final repeat = await NudgeBackgroundService.runBackgroundCheck(
        now: afternoon.add(const Duration(minutes: 15)),
        readTodayEntries: () async => [
          ScreenTimeEntry(
            date: today,
            app: 'com.instagram.android',
            appLabel: 'Instagram',
            minutes: 52,
          ),
        ],
      );
      expect(repeat, isEmpty);
      expect(shown, hasLength(1));
    });
  });
}
