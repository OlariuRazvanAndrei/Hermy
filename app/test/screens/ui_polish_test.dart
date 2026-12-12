import 'package:confetti/confetti.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/screens/goals_screen.dart';
import 'package:hermes_app/screens/home_screen.dart';
import 'package:hermes_app/screens/screen_time_screen.dart';
import 'package:hermes_app/services/appearance_service.dart';
import 'package:hermes_app/theme.dart';
import 'package:hermes_app/widgets/empty_view.dart';
import 'package:hermes_app/widgets/hermes_motion.dart';
import 'package:hermes_app/widgets/screen_time_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  group('UI polish, motion, confetti, empty states & dark theme', () {
    testWidgets(
      'GoalsScreen mounts ConfettiWidget and plays it on activity check-in when animations are enabled',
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

        final confettiWidget =
            tester.widget<ConfettiWidget>(find.byType(ConfettiWidget));
        expect(
          confettiWidget.confettiController.state,
          ConfettiControllerState.stopped,
        );

        final cititCard = find.ancestor(
          of: find.text('Citit'),
          matching: find.byType(Card),
        );
        await tester.tap(
          find.descendant(of: cititCard, matching: find.text('Bifează azi')),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          confettiWidget.confettiController.state,
          ConfettiControllerState.playing,
        );
        // Let the short burst, reload delay, and snackbar timer finish cleanly.
        await pumpUntilLoaded(tester);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump();
      },
    );

    testWidgets(
      'GoalsScreen suppresses confetti and HermesEntrance skips animations when disableAnimations is true',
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

        final confettiWidget =
            tester.widget<ConfettiWidget>(find.byType(ConfettiWidget));
        final cititCard = find.ancestor(
          of: find.text('Citit'),
          matching: find.byType(Card),
        );
        await tester.tap(
          find.descendant(of: cititCard, matching: find.text('Bifează azi')),
        );
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          confettiWidget.confettiController.state,
          ConfettiControllerState.stopped,
        );
        await tester.pump(const Duration(seconds: 5));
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
                  index: 3,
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
              icon: Icons.flag_outlined,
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
      'Home, Goals and ScreenTime render cleanly in dark theme without exceptions',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);
        AppearanceService.instance.mode.value = ThemeMode.dark;

        await tester.pumpWidget(const HermesApp());
        await tester.pump();
        await pumpUntilLoaded(tester);

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        for (final label in const ['Goluri', 'Screen time']) {
          await tester.tap(
            find.descendant(
              of: find.byType(NavigationBar),
              matching: find.text(label),
            ),
          );
          await pumpUntilLoaded(tester);
          expect(tester.takeException(), isNull);
        }
        expect(find.byType(ScreenTimeScreen), findsOneWidget);
      },
    );
  });
}
