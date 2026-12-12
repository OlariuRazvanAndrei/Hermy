import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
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
import 'package:hermes_app/widgets/loading_view.dart';
import 'package:hermes_app/widgets/screen_time_chart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'screen_test_helpers.dart';

void main() {
  group('Nature theme, sage tick animation, optimistic check-in & dark mode', () {
    testWidgets(
      'GoalsScreen ticks optimistically right away, animates sage circle + leaf, and never flashes LoadingView',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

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
        expect(state.isAnimating, isTrue);
        expect(find.byType(LoadingView), findsNothing);

        // Advance mid-animation (sage fill -> leaf sprout).
        await tester.pump(const Duration(milliseconds: 300));
        expect(state.isAnimating, isTrue);
        expect(find.byType(LoadingView), findsNothing);

        // Finish animation and API call cleanly.
        await tester.pump(const Duration(milliseconds: 500));
        expect(state.animationValue, 1.0);
        expect(
          find.textContaining('20 de minute pentru tine azi'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'GoalsScreen skips sage tick animation immediately when disableAnimations is true',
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

        expect(state.isAnimating, isFalse);
        expect(state.animationValue, 1.0);
        expect(
          find.descendant(of: cititCard, matching: find.text('Bifat azi')),
          findsOneWidget,
        );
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
      'ScreenTimeWeekChart renders empty note when 7-day entries are missing',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: Scaffold(
              body: ScreenTimeWeekChart(
                entries: const [],
                today: DateTime(2026, 12, 12),
                baselineMinutes: 0,
              ),
            ),
          ),
        );

        expect(find.byType(BarChart), findsOneWidget);
        expect(
          find.text('Încă nu sunt date pentru ultimele 7 zile.'),
          findsOneWidget,
        );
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
