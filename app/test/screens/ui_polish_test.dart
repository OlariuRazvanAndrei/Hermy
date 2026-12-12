import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/screens/chat_screen.dart';
import 'package:hermes_app/screens/goals_screen.dart';
import 'package:hermes_app/screens/home_screen.dart';
import 'package:hermes_app/screens/screen_time_screen.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:hermes_app/services/appearance_service.dart';
import 'package:hermes_app/theme.dart';
import 'package:hermes_app/widgets/empty_view.dart';
import 'package:hermes_app/widgets/goal_tick.dart';
import 'package:hermes_app/widgets/hermes_motion.dart';
import 'package:hermes_app/widgets/hermes_refresh.dart';
import 'package:hermes_app/widgets/leaf_burst.dart';
import 'package:hermes_app/widgets/loading_view.dart';
import 'package:hermes_app/widgets/mascot_habitat.dart';
import 'package:hermes_app/widgets/mascot_view.dart';
import 'package:hermes_app/widgets/screen_time_chart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'screen_test_helpers.dart';

void main() {
  group('Nature theme polish: check-in animations, refresh, plant chart & chat keyboard', () {
    testWidgets(
      'GoalsScreen ticks optimistically in DEMO mode, triggers haptic, animates fill + leaf, and never flashes LoadingView',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        final haptics = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments?.toString() ?? '');
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const GoalsScreen(),
          ),
        );
        await pumpUntilLoaded(tester);

        final cititCard = find.ancestor(
          of: find.text('Citit'),
          matching: find.byType(Card),
        );
        final tickControl = find.descendant(
          of: cititCard,
          matching: find.byType(GoalCheckinControl),
        );
        final state = tester.state<GoalCheckinControlState>(tickControl);
        expect(state.animationValue, 0.0);

        await tester.tap(
          find.descendant(of: cititCard, matching: find.text('Bifează azi')),
        );
        // Optimistic update happens on the very next frame — before the 250 ms
        // simulated API call completes.
        await tester.pump();
        expect(
          find.descendant(of: cititCard, matching: find.text('Bifat azi')),
          findsOneWidget,
        );
        expect(haptics, contains('HapticFeedbackType.lightImpact'));
        expect(state.isAnimating, isTrue);
        expect(find.byType(LoadingView), findsNothing);

        // Advance mid-animation (sage fill + overlay leaf rain mounted).
        await tester.pump(const Duration(milliseconds: 300));
        expect(state.isAnimating, isTrue);
        expect(find.byType(LeafBurstOverlay), findsOneWidget);
        expect(LeafBurstOverlay.leafCount, inInclusiveRange(8, 12));
        expect(find.byType(LoadingView), findsNothing);

        // Mid-flight of the 800 ms leaf rain: circle finished filling, leaves still falling.
        await tester.pump(const Duration(milliseconds: 400));
        expect(state.animationValue, 1.0);
        expect(find.byType(LeafBurstOverlay), findsOneWidget);

        // After 800 ms total for the burst: overlay removes itself cleanly.
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump();
        expect(find.byType(LeafBurstOverlay), findsNothing);
        expect(
          find.textContaining('20 de minute pentru tine azi'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'GoalCheckinControl fills instantly + plays 150 ms opacity feedback when disableAnimations is true',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const GoalsScreen(),
          ),
        );
        await pumpUntilLoaded(tester);

        final cititCard = find.ancestor(
          of: find.text('Citit'),
          matching: find.byType(Card),
        );
        final tickControl = find.descendant(
          of: cititCard,
          matching: find.byType(GoalCheckinControl),
        );
        final state = tester.state<GoalCheckinControlState>(tickControl);

        await tester.tap(
          find.descendant(of: cititCard, matching: find.text('Bifează azi')),
        );
        await tester.pump();

        // Circle fills immediately with no positional/scale motion, while a
        // minimal 150 ms opacity transition confirms the tap.
        expect(state.isAnimating, isFalse);
        expect(state.animationValue, 1.0);
        expect(state.isReducedFadeAnimating, isTrue);
        expect(state.reducedOpacity, lessThan(1.0));
        expect(
          find.descendant(of: cititCard, matching: find.text('Bifat azi')),
          findsOneWidget,
        );

        // Mid-fade (~75 ms): opacity is smoothly rising without leaf burst.
        await tester.pump(const Duration(milliseconds: 75));
        expect(find.byType(LeafBurstOverlay), findsNothing);
        expect(state.isReducedFadeAnimating, isTrue);
        expect(state.reducedOpacity, greaterThan(0.55));
        expect(state.reducedOpacity, lessThan(1.0));

        // After 150 ms total: opacity settles cleanly at 1.0.
        await tester.pump(const Duration(milliseconds: 100));
        expect(state.isReducedFadeAnimating, isFalse);
        expect(state.reducedOpacity, 1.0);

        await pumpUntilLoaded(tester);
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'HomeScreen tapping the circle on Citit in DEMO mode triggers haptic, animates fill + leaf without LoadingView flash, and updates stats',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        final haptics = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments?.toString() ?? '');
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const HomeScreen(),
          ),
        );
        await pumpUntilLoaded(tester);

        final cititTile = find.widgetWithText(ListTile, 'Citit');
        final cititCircle = find.descendant(
          of: cititTile,
          matching: find.byType(GoalTickBadge),
        );
        final state = tester.state<GoalTickBadgeState>(cititCircle);
        expect(state.animationValue, 0.0);

        await tester.tap(cititCircle);
        await tester.pump();

        expect(haptics, contains('HapticFeedbackType.lightImpact'));
        expect(state.isAnimating, isTrue);
        expect(find.byType(LoadingView), findsNothing);

        // Mid-animation (~300 ms, after API delay): tick and overlay leaf rain active, no LoadingView flash.
        await tester.pump(const Duration(milliseconds: 300));
        expect(state.isAnimating, isTrue);
        expect(find.byType(LeafBurstOverlay), findsOneWidget);
        expect(find.byType(LoadingView), findsNothing);

        // Settle animation + stats reload; overlay cleans up after ~800 ms.
        await pumpUntilLoaded(tester);
        expect(state.animationValue, 1.0);
        expect(find.byType(LeafBurstOverlay), findsNothing);
        expect(mascotIn(MascotState.excited), findsOneWidget);
        expect(find.text('44% din țintă · serie 6 zile'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'HomeScreen circle fills instantly + runs 150 ms opacity fade under disableAnimations',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const HomeScreen(),
          ),
        );
        await pumpUntilLoaded(tester);

        final cititTile = find.widgetWithText(ListTile, 'Citit');
        final cititCircle = find.descendant(
          of: cititTile,
          matching: find.byType(GoalTickBadge),
        );
        final state = tester.state<GoalTickBadgeState>(cititCircle);

        await tester.tap(cititCircle);
        await tester.pump();

        expect(state.isAnimating, isFalse);
        expect(state.animationValue, 1.0);
        expect(state.isReducedFadeAnimating, isTrue);
        expect(state.reducedOpacity, lessThan(1.0));

        await tester.pump(const Duration(milliseconds: 160));
        expect(find.byType(LeafBurstOverlay), findsNothing);
        expect(state.isReducedFadeAnimating, isFalse);
        expect(state.reducedOpacity, 1.0);

        await pumpUntilLoaded(tester);
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'GoalsScreen reverts optimistic tick and shows SnackBar if API check-in fails',
      (tester) async {
        setPhoneViewport(tester);
        final mockClient = MockClient((request) async {
          if (request.method == 'GET' && request.url.path.endsWith('/goals')) {
            return http.Response(
              jsonEncode([
                {
                  'id': 'g-1',
                  'user_id': 'u-1',
                  'title': 'Citit',
                  'type': 'activity',
                  'minutes': 20,
                  'target': 25,
                  'unit': 'zile',
                  'start_date': '2026-12-01',
                  'end_date': '2026-12-31',
                },
              ]),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.method == 'GET' && request.url.path.endsWith('/stats')) {
            return http.Response(
              jsonEncode({
                'mascot_state': 'happy',
                'mascot_message': 'Bună!',
                'reclaimed_minutes': 60,
                'invested_minutes': 0,
                'baseline_minutes': 240,
                'screen_time_today_minutes': 180,
                'streak_days': 2,
                'goals': [
                  {
                    'goal_id': 'g-1',
                    'title': 'Citit',
                    'type': 'activity',
                    'done_today': false,
                    'percent': 20,
                    'streak_days': 2,
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.method == 'POST' && request.url.path.endsWith('/checkin')) {
            return http.Response(
              jsonEncode({'detail': 'Eroare de server'}),
              500,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('Not found', 404);
        });

        final previousOverride = ApiService.instanceOverride;
        ApiService.instanceOverride = ApiService.forConfig(
          demo: false,
          apiUrl: 'https://test.local',
          client: mockClient,
        );
        addTearDown(() => ApiService.instanceOverride = previousOverride);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const GoalsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bifează azi'), findsOneWidget);
        await tester.tap(find.text('Bifează azi'));
        // Let the failed HTTP response complete and revert state.
        await tester.pumpAndSettle();

        expect(find.text('Bifează azi'), findsOneWidget);
        expect(find.text('Bifat azi'), findsNothing);
        expect(
          find.text('Nu am putut salva check-in-ul. Mai încearcă.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'HermesRefreshIndicator and HermesRefreshButton rotate calmly at 1.2 s linear and stop under disableAnimations',
      (tester) async {
        final refreshCompleter = Completer<void>();
        final buttonCompleter = Completer<void>();

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: Scaffold(
              appBar: AppBar(
                actions: [
                  HermesRefreshButton(
                    onRefresh: () => buttonCompleter.future,
                  ),
                ],
              ),
              body: HermesRefreshIndicator(
                onRefresh: () => refreshCompleter.future,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [SizedBox(height: 600, child: Text('Conținut'))],
                ),
              ),
            ),
          ),
        );

        final indicatorState = tester.state<HermesRefreshIndicatorState>(
          find.byType(HermesRefreshIndicator),
        );
        final buttonState = tester.state<HermesRefreshButtonState>(
          find.byType(HermesRefreshButton),
        );

        expect(indicatorState.rotationDuration, const Duration(milliseconds: 1200));
        expect(buttonState.rotationDuration, const Duration(milliseconds: 1200));

        // Trigger pull-to-refresh indicator.
        final indicatorFuture = indicatorState.triggerRefreshForTest();
        await tester.pump();
        expect(indicatorState.isRefreshing, isTrue);
        expect(indicatorState.isSpinning, isTrue);
        final refreshIcon = tester.widget<PhosphorIcon>(
          find.descendant(
            of: find.byType(HermesRefreshIndicator),
            matching: find.byType(PhosphorIcon),
          ),
        );
        expect(refreshIcon.color, HermesTokens.light.accentStrong);

        // Trigger top-bar refresh button.
        await tester.tap(find.byType(HermesRefreshButton));
        await tester.pump();
        expect(buttonState.isSpinning, isTrue);

        refreshCompleter.complete();
        buttonCompleter.complete();
        await indicatorFuture;
        await tester.pumpAndSettle();

        expect(indicatorState.isRefreshing, isFalse);
        expect(indicatorState.isSpinning, isFalse);
        expect(buttonState.isSpinning, isFalse);
      },
    );

    testWidgets(
      'HermesEntrance renders child directly under reduced motion without pending timers',
      (tester) async {
        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Scaffold(
                body: HermesEntrance(
                  child: Text('Card static'),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Card static'), findsOneWidget);
      },
    );

    testWidgets('EmptyView renders title, message and optional action',
        (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildHermesTheme(),
          home: Scaffold(
            body: EmptyView(
              icon: PhosphorIconsDuotone.plant,
              title: 'Niciun gol încă',
              message: 'Adaugă primul tău gol.',
              actionLabel: 'Gol nou',
              onAction: () => tapped++,
            ),
          ),
        ),
      );

      expect(find.text('Niciun gol încă'), findsOneWidget);
      expect(find.text('Adaugă primul tău gol.'), findsOneWidget);
      await tester.tap(find.text('Gol nou'));
      expect(tapped, 1);
    });

    testWidgets(
      'ScreenTimeWeekChart renders empty dotted pots, 0-reclaimed bud, tall plant, 600 ms growth and tap tooltip',
      (tester) async {
        final today = DateTime(2026, 12, 12);
        final entries = [
          // 2 days ago: 320 min (> 300 baseline -> 0 min reclaimed -> tiny bud)
          ScreenTimeEntry(
            userId: 'u',
            date: DateTime(2026, 12, 10),
            app: 'com.instagram.android',
            minutes: 320,
          ),
          // Today: 180 min (300 - 180 = 120 min reclaimed -> tall plant)
          ScreenTimeEntry(
            userId: 'u',
            date: today,
            app: 'com.instagram.android',
            minutes: 180,
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: Scaffold(
              body: ScreenTimeWeekChart(
                entries: entries,
                today: today,
                baselineMinutes: 300,
              ),
            ),
          ),
        );

        final chartState = tester.state<ScreenTimeWeekChartState>(
          find.byType(ScreenTimeWeekChart),
        );
        expect(
          find.descendant(
            of: find.byType(ScreenTimeWeekChart),
            matching: find.byType(Card),
          ),
          findsNothing,
        );
        expect(chartState.isAnimating, isTrue);

        // Mid-entrance (~200 ms): left jar rises ahead of Today's jar (staggered).
        await tester.pump(const Duration(milliseconds: 200));
        final mid = chartState.animationValue;
        expect(mid, greaterThan(0.0));
        expect(mid, lessThan(1.0));
        expect(
          ScreenTimeWeekChartState.jarProgressAt(0, mid),
          greaterThan(ScreenTimeWeekChartState.jarProgressAt(6, mid)),
        );

        // Advance through the rest of the 600 ms coordinated jar + plant rise.
        await tester.pump(const Duration(milliseconds: 450));
        expect(chartState.animationValue, 1.0);
        expect(ScreenTimeWeekChartState.jarProgressAt(0, 1.0), 1.0);
        expect(ScreenTimeWeekChartState.jarProgressAt(6, 1.0), 1.0);

        expect(find.text('0m'), findsOneWidget);
        expect(find.text('2h'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(5));
        expect(find.text('Media 5h'), findsNothing);
        expect(
          find.text('Înălțimea borcanului = timpul recâștigat în ziua aceea'),
          findsOneWidget,
        );
        expect(chartState.dayRatios, [
          null,
          null,
          null,
          null,
          0.0,
          null,
          1.0,
        ]);

        // Tap missing-data day -> tooltip says no recorded data.
        await tester.tap(find.text('Lu'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Fără date înregistrate'), findsOneWidget);

        // Tap 0-reclaimed day -> tooltip shows both screen time and 0 reclaimed.
        await tester.tap(find.text('0m'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Screen time: 5h 20m · Recâștigat: 0 min'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ScreenTimeWeekChart renders empty note and skips growth animation under disableAnimations',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: buildHermesTheme(),
              home: Scaffold(
                body: ScreenTimeWeekChart(
                  entries: const [],
                  today: DateTime(2026, 12, 12),
                  baselineMinutes: 0,
                ),
              ),
            ),
          ),
        );

        final chartState = tester.state<ScreenTimeWeekChartState>(
          find.byType(ScreenTimeWeekChart),
        );
        expect(chartState.isAnimating, isFalse);
        expect(chartState.animationValue, 1.0);
        expect(find.text('—'), findsNWidgets(7));
        expect(
          find.text('Încă nu sunt date pentru ultimele 7 zile.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ChatScreen keeps MascotHabitat and MascotView fixed when keyboard opens without jumping',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const HermesApp());
        await tester.pump();
        await pumpUntilLoaded(tester);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Chat'),
          ),
        );
        await pumpUntilLoaded(tester);

        final chatFinder = find.byType(ChatScreen);
        final habitatFinder = find.descendant(
          of: chatFinder,
          matching: find.byType(MascotHabitat),
        );
        final mascotFinder = find.descendant(
          of: chatFinder,
          matching: find.byType(MascotView),
        );
        final fieldFinder = find.descendant(
          of: chatFinder,
          matching: find.byType(TextField),
        );

        final initialHabitatRect = tester.getRect(habitatFinder);
        final initialMascotRect = tester.getRect(mascotFinder);
        final initialFieldBottom = tester.getBottomLeft(fieldFinder).dy;

        // Focus input and step the soft keyboard open across frames like Android IME.
        await tester.tap(fieldFinder);
        await tester.pump();

        for (final keyboardHeight in const [90.0, 180.0, 260.0, 310.0]) {
          tester.view.viewInsets = FakeViewPadding(
            bottom: keyboardHeight * tester.view.devicePixelRatio,
          );
          await tester.pump(const Duration(milliseconds: 50));

          expect(tester.getRect(habitatFinder), initialHabitatRect);
          expect(tester.getRect(mascotFinder), initialMascotRect);
          expect(tester.takeException(), isNull);
        }

        // Input field rose smoothly above the keyboard while habitat stayed still.
        final openFieldBottom = tester.getBottomLeft(fieldFinder).dy;
        expect(openFieldBottom, lessThan(initialFieldBottom - 180));

        // Reset keyboard insets cleanly (MascotView runs an infinite idle
        // breathing loop, so pump a fixed duration instead of pumpAndSettle).
        tester.view.resetViewInsets();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.getRect(habitatFinder), initialHabitatRect);
        expect(tester.getRect(mascotFinder), initialMascotRect);
      },
    );

    testWidgets(
      'Home, Goals, Chat and ScreenTime render cleanly in dark theme without exceptions',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);
        AppearanceService.instance.mode.value = ThemeMode.dark;

        await tester.pumpWidget(const HermesApp());
        await tester.pump();
        await pumpUntilLoaded(tester);

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        for (final entry in const [
          ('Goluri', GoalsScreen),
          ('Chat', ChatScreen),
          ('Screen time', ScreenTimeScreen),
        ]) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(entry.$1),
            ),
          );
          await pumpUntilLoaded(tester);
          expect(tester.takeException(), isNull);
          expect(find.byType(entry.$2), findsOneWidget);
        }
      },
    );
  });
}
