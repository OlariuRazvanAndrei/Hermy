import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/services/scroll_timer_service.dart';
import 'package:hermes_app/theme.dart';
import 'package:hermes_app/widgets/scroll_timer_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('hermes/scroll_timer');

Goal _goal(GoalType type, {String? app}) => Goal(
      title: 'Test',
      type: type,
      minutes: 60,
      app: app,
      target: 7,
      unit: 'zile',
      startDate: DateTime(2026, 12, 1),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  var canDraw = true;

  setUp(() {
    calls.clear();
    canDraw = true;
    SharedPreferences.setMockInitialValues({});
    ScrollTimerService.instance.supportedOverride = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'canDrawOverlays' ? canDraw : null;
    });
  });

  tearDown(() {
    ScrollTimerService.instance.supportedOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  test('watches the default scroll apps plus the screen_limit goal apps', () {
    final apps = ScrollTimerService.watchedApps([
      _goal(GoalType.screenLimit, app: 'com.example.feed'),
      _goal(GoalType.screenLimit, app: 'com.instagram.android'),
      _goal(GoalType.activity),
    ]);

    expect(apps, contains('com.instagram.android'));
    expect(apps, contains('com.google.android.youtube'));
    expect(apps, contains('com.example.feed'));
    expect(apps.where((app) => app == 'com.instagram.android'), hasLength(1));
  });

  testWidgets('the switch starts the timer when the overlay is allowed',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildHermesTheme(),
      home: const Scaffold(body: ScrollTimerCard(goals: [])),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final start = calls.singleWhere((call) => call.method == 'start');
    expect((start.arguments as Map)['packages'], contains('com.instagram.android'));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(await ScrollTimerService.instance.isEnabled(), isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(calls.last.method, 'stop');
    expect(await ScrollTimerService.instance.isEnabled(), isFalse);
  });

  testWidgets('without the overlay permission it opens the settings instead',
      (tester) async {
    canDraw = false;
    await tester.pumpWidget(MaterialApp(
      theme: buildHermesTheme(),
      home: const Scaffold(body: ScrollTimerCard(goals: [])),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(calls.map((call) => call.method), isNot(contains('start')));
    expect(calls.map((call) => call.method), contains('openOverlaySettings'));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });
}
