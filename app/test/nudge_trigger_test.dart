import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/screens/screen_time_screen.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Stage C nudge triggers', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      NotificationService.instance.onShowForTest = null;
    });

    tearDown(() {
      NotificationService.instance.onShowForTest = null;
    });

    test('checkNudgesForEntries sends once and deduplicates on next sync',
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

      // 2026-07-10 14:00 Romania (UTC+3 -> 11:00 UTC).
      final afternoon = DateTime.utc(2026, 7, 10, 11, 0);
      final today = romaniaDay(afternoon);
      final api = ApiService.create(demo: true, clock: () => afternoon);

      final entriesNear = [
        ScreenTimeEntry(
          date: today,
          app: 'com.instagram.android',
          appLabel: 'Instagram',
          minutes: 50,
        ),
      ];

      final first = await ScreenTimeService.instance
          .checkNudgesForEntries(entriesNear, now: afternoon, api: api);
      expect(first, hasLength(1));
      expect(shown, hasLength(1));
      expect(shown.single.body, contains('10 min'));
      expect(shown.single.body, contains('Instagram'));

      // Same day, still near -> alreadySent suppresses duplicate.
      final second = await ScreenTimeService.instance
          .checkNudgesForEntries(entriesNear, now: afternoon, api: api);
      expect(second, isEmpty);
      expect(shown, hasLength(1));

      // Crossing 100% -> sends exceeded nudge suggesting Citit (unticked in demo).
      final entriesOver = [
        ScreenTimeEntry(
          date: today,
          app: 'com.instagram.android',
          appLabel: 'Instagram',
          minutes: 65,
        ),
      ];
      final third = await ScreenTimeService.instance
          .checkNudgesForEntries(entriesOver, now: afternoon, api: api);
      expect(third, hasLength(1));
      expect(shown, hasLength(2));
      expect(shown.last.body, contains('60 min'));
      expect(shown.last.body, contains('Citit'));
    });

    testWidgets(
        'long press on a limit row sends a forced near nudge on demo data',
        (tester) async {
      const usageChannel = MethodChannel('usage_stats');
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(usageChannel, (call) async {
        if (call.method == 'isUsagePermission') return false;
        return null;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(usageChannel, null);
      });

      final shown = <({int id, String title, String body, String channelId})>[];
      NotificationService.instance.onShowForTest = ({
        required int id,
        required String title,
        required String body,
        required String channelId,
      }) async {
        shown.add((id: id, title: title, body: body, channelId: channelId));
      };

      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await tester.pumpWidget(const MaterialApp(home: ScreenTimeScreen()));
      await settle();

      // Skip Usage access so the demo screen time (Instagram 42/60 min) shows.
      final skip = find.text('Nu acum');
      if (skip.evaluate().isNotEmpty) {
        await tester.ensureVisible(skip);
        await tester.tap(skip);
        await settle();
      }

      // Limit title from mock/demo data (42/60 min < 80% -> forces near nudge).
      final limitFinder = find.textContaining('Instagram').first;
      await tester.ensureVisible(limitFinder);
      await tester.longPress(limitFinder);
      await tester.pump();

      expect(shown, hasLength(1));
      expect(shown.single.channelId, NotificationService.nudgesChannelId);
      expect(shown.single.body, contains('Instagram'));
      expect(shown.single.body, contains('18 min'));
    });
  });
}
