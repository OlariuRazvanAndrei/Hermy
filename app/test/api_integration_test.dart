import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/config.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/services/nudge_background_service.dart';
import 'package:hermes_app/services/screen_time_service.dart';
import 'package:hermes_app/widgets/error_view.dart';
import 'package:hermes_app/widgets/loading_view.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How ApiService picks its data source (mock / demo / real backend) and what
/// the real backend changes for screen time and nudges.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = romaniaDay(DateTime.now());
  final instagramLimit = Goal(
    id: '3',
    title: 'Max 1h pe Instagram',
    type: GoalType.screenLimit,
    minutes: 60,
    app: 'com.instagram.android',
    target: 7,
    unit: 'zile',
    startDate: DateTime(today.year, today.month, today.day - 3),
  );

  late List<http.Request> requests;

  /// A tiny fake backend: answers like the real one for the paths we use.
  MockClient fakeBackend() {
    requests = [];
    return MockClient((request) async {
      requests.add(request);
      final route = '${request.method} ${request.url.path}';
      final Object? body = switch (route) {
        'GET /goals' => [instagramLimit.toJson()],
        'GET /checkin' => <Object>[],
        'GET /stats' => {'mascot_state': 'happy', 'reclaimed_minutes': 30},
        'POST /screen-time' => null,
        _ => {'detail': 'Not Found'},
      };
      final status = switch (route) {
        'POST /screen-time' => 204,
        'GET /goals' || 'GET /checkin' || 'GET /stats' => 200,
        _ => 404,
      };
      return http.Response.bytes(
          body == null ? [] : utf8.encode(jsonEncode(body)), status);
    });
  }

  /// Fails the test if the mock or demo data ever reaches the network.
  MockClient noNetwork() =>
      MockClient((request) async => fail('unexpected HTTP: ${request.url}'));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    NotificationService.instance.onShowForTest = null;
  });

  group('data source selection', () {
    test('real backend only with an API_URL and outside demo mode', () {
      expect(useRealApi(demo: false, apiUrl: ''), isFalse);
      expect(useRealApi(demo: false, apiUrl: 'https://x'), isTrue);
      expect(useRealApi(demo: true, apiUrl: 'https://x'), isFalse);
      expect(useRealApi(demo: true, apiUrl: ''), isFalse);
      // Tests run without --dart-define: the app defaults to the mock.
      expect(kApiUrl, isEmpty);
      expect(kUseRealApi, isFalse);
      expect(ApiService.instance.isSimulated, isTrue);
    });

    test('no API_URL: mock data, labelled as demo, no HTTP', () async {
      final api = ApiService.forConfig(
          demo: false, apiUrl: '', client: noNetwork());
      expect(api.isSimulated, isTrue);
      expect(api.screenTimeIsSimulated, isTrue);
      expect(api.serverWakingUp.value, isFalse);
      final goals = await api.getGoals();
      expect(goals.first.title, 'Sala de 3 ori pe saptamana');
    });

    test('DEMO=true wins over API_URL: demo data, no HTTP', () async {
      final api = ApiService.forConfig(
          demo: true, apiUrl: 'http://test:8000', client: noNetwork());
      expect(api.isSimulated, isTrue);
      expect(api.screenTimeIsSimulated, isTrue);
      final goals = await api.getGoals();
      expect(goals.map((g) => g.title), contains('Sală'));
      await api.uploadScreenTime(const []); // ignored in demo mode
    });

    test('API_URL: every call goes to the backend, nothing is simulated',
        () async {
      final api = ApiService.forConfig(
          demo: false, apiUrl: 'http://test:8000', client: fakeBackend());
      expect(api.isSimulated, isFalse);
      expect(api.screenTimeIsSimulated, isFalse);

      expect((await api.getGoals()).single.title, 'Max 1h pe Instagram');
      expect((await api.getStats()).reclaimedMinutes, 30);
      expect(await api.getCheckins(), isEmpty);
      await api.uploadScreenTime([
        ScreenTimeEntry(date: today, app: 'com.whatsapp', minutes: 12),
      ]);
      expect(requests.map((r) => '${r.method} ${r.url}'), [
        'GET http://test:8000/goals',
        'GET http://test:8000/stats',
        'GET http://test:8000/checkin',
        'POST http://test:8000/screen-time',
      ]);
      // Screens listen to ApiService.dataVersion: it must see backend writes.
      expect(api.dataVersion.value, 1);

      // A route the backend doesn't have yet (/chat, R4): Romanian message.
      await expectLater(
        api.getChatHistory(),
        throwsA(isA<ApiException>().having((e) => e.message, 'message',
            'Funcția nu e disponibilă încă pe server.')),
      );
    });
  });

  group('real backend: screen time and nudges', () {
    test('getGoals from the backend fills the nudge cache', () async {
      final api = ApiService.forConfig(
          demo: false, apiUrl: 'http://test:8000', client: fakeBackend());
      await api.getGoals();
      await Future<void>.delayed(Duration.zero);
      final cached = await loadCachedGoalsForNudges();
      expect(cached.single.app, 'com.instagram.android');
    });

    test('nudges fall back to the cached goals when the server is down',
        () async {
      await cacheGoalsForNudges([instagramLimit]);
      final shown = <String>[];
      NotificationService.instance.onShowForTest = ({
        required int id,
        required String title,
        required String body,
        required String channelId,
      }) async {
        shown.add(body);
      };
      final offline = ApiService.forConfig(
        demo: false,
        apiUrl: 'http://test:8000',
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      // 14:00 in Romania, outside the quiet hours.
      final afternoon = DateTime.utc(today.year, today.month, today.day, 11);

      final nudges = await ScreenTimeService.instance.checkNudgesForEntries(
        [
          ScreenTimeEntry(
              date: romaniaDay(afternoon),
              app: 'com.instagram.android',
              minutes: 65),
        ],
        now: afternoon,
        api: offline,
      );
      expect(nudges, hasLength(1));
      expect(shown.single, contains('60 min'));
    });

    testWidgets('sync uploads to POST /screen-time once, without a loop',
        (tester) async {
      const channel = MethodChannel('usage_stats');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
          (call) async {
        if (call.method == 'isUsagePermission') return true;
        if (call.method == 'queryEvents') return <Map<String, String>>[];
        return null;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        ScreenTimeService.instance.apiOverride = null;
      });
      final api = ApiService.forConfig(
          demo: false, apiUrl: 'http://test:8000', client: fakeBackend());
      ScreenTimeService.instance.apiOverride = api;
      // What the screens do: reload on every write. Never sync from here.
      var reloads = 0;
      api.dataVersion.addListener(() => reloads++);

      // The real HTTP client isn't used: MockClient answers right away.
      await tester.runAsync(() => ScreenTimeService.instance.sync());
      await tester.pump(const Duration(seconds: 1));

      expect(requests.map((r) => '${r.method} ${r.url.path}'),
          ['POST /screen-time']);
      expect(jsonDecode(requests.single.body), isEmpty);
      expect(reloads, 1);
      expect(ScreenTimeService.instance.hasUploaded, isTrue);
    });
  });

  group('loading and errors', () {
    testWidgets('"Se trezește serverul…" only while the server wakes up',
        (tester) async {
      final waking = ValueNotifier(false);
      await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: LoadingView(wakingUp: waking))));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('Se trezește serverul'), findsNothing);

      waking.value = true;
      await tester.pump();
      expect(find.textContaining('Se trezește serverul'), findsOneWidget);
    });

    testWidgets('ErrorView shows a friendly message and retries',
        (tester) async {
      var retries = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const ApiException('Nu am putut contacta serverul.'),
            onRetry: () => retries++,
          ),
        ),
      ));
      expect(find.text('Nu am putut contacta serverul.'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      await tester.tap(find.text('Reîncearcă'));
      expect(retries, 1);

      expect(ErrorView.messageFor(StateError('bug')),
          'Ceva nu a mers. Mai încearcă.');
    });
  });
}
