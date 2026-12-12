import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/models/checkin.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/screens/home_screen.dart';
import 'package:hermes_app/services/screen_time_service.dart' show romaniaDay;
import 'package:hermes_app/widgets/demo_label.dart';
import 'package:hermes_app/widgets/goal_tick.dart';
import 'package:hermes_app/widgets/mascot_view.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  group('HomeScreen (demo mode)', () {
    testWidgets(
      'displays demo badge, happy mascot, reclaimed time and all goal cards',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
        await pumpUntilLoaded(tester);

        // Demo badge
        expect(find.byType(DemoLabel), findsOneWidget);
        expect(find.text('Date demo'), findsOneWidget);

        // Mascot happy + message
        expect(mascotIn(MascotState.happy), findsOneWidget);
        expect(
          find.text('Bun început! Mai ai de bifat: Citit.'),
          findsOneWidget,
        );

        // Metrics (kept separate: reclaimed vs invested)
        expect(find.text('Timp recâștigat'), findsOneWidget);
        expect(find.text('2h'), findsOneWidget);
        expect(find.text('față de media de 5h'), findsOneWidget);
        expect(find.text('Timp investit în tine'), findsOneWidget);
        expect(find.text('1h'), findsOneWidget);
        expect(find.text('Screen time azi'), findsOneWidget);
        expect(find.text('3h'), findsOneWidget);
        expect(find.text('serie: 6 zile la rând'), findsOneWidget);

        // Goal cards: Sală 62% ticked, Citit 40% unticked, Instagram 42/60 min
        final salaTile = find.widgetWithText(ListTile, 'Sală');
        expect(salaTile, findsOneWidget);
        expect(find.text('62% din țintă · serie 3 zile'), findsOneWidget);
        expect(
          find.descendant(
            of: salaTile,
            matching: find.byWidgetPredicate(
              (w) => w is GoalTickBadge && w.done && !w.exceeded,
            ),
          ),
          findsOneWidget,
        );

        final cititTile = find.widgetWithText(ListTile, 'Citit');
        expect(cititTile, findsOneWidget);
        expect(find.text('40% din țintă · serie 5 zile'), findsOneWidget);
        expect(
          find.descendant(
            of: cititTile,
            matching: find.byWidgetPredicate(
              (w) => w is GoalTickBadge && !w.done,
            ),
          ),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Max 60 min Instagram'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final instagramTile = find.widgetWithText(
          ListTile,
          'Max 60 min Instagram',
        );
        expect(instagramTile, findsOneWidget);
        expect(find.text('42 min din 1h folosite'), findsOneWidget);
        expect(
          find.descendant(
            of: instagramTile,
            matching: find.byWidgetPredicate(
              (w) => w is GoalTickBadge && w.done && !w.exceeded,
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ticking Citit turns the mascot excited and updates Citit to 44%',
      (tester) async {
        final api = useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
        await pumpUntilLoaded(tester);

        expect(mascotIn(MascotState.happy), findsOneWidget);
        expect(find.text('40% din țintă · serie 5 zile'), findsOneWidget);

        final checkinFuture = api.addCheckin(
          Checkin(
            goalId: '2',
            date: romaniaDay(demoFixedNow),
            done: true,
          ),
        );
        await pumpUntilLoaded(tester);
        await checkinFuture;
        await pumpUntilLoaded(tester);

        expect(mascotIn(MascotState.excited), findsOneWidget);
        expect(mascotIn(MascotState.happy), findsNothing);
        expect(
          find.textContaining('Tot ce ți-ai propus azi e bifat!'),
          findsOneWidget,
        );
        expect(find.text('1h 20m'), findsOneWidget);
        expect(find.text('2h'), findsOneWidget);
        expect(find.text('44% din țintă · serie 6 zile'), findsOneWidget);

        final cititTile = find.widgetWithText(ListTile, 'Citit');
        expect(
          find.descendant(
            of: cititTile,
            matching: find.byWidgetPredicate(
              (w) => w is GoalTickBadge && w.done && !w.exceeded,
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'long press on mascot opens Chat tab with "Check-in acum"',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const HermesApp());
        // Let AppGate read onboarding_done from SharedPreferences.
        await tester.pump();
        await pumpUntilLoaded(tester);

        final homeMascot = find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(MascotView),
        );
        expect(homeMascot, findsOneWidget);
        await tester.longPress(homeMascot);
        await pumpUntilLoaded(tester, steps: 8);

        expect(find.text('Check-in acum'), findsOneWidget);
        expect(
          find.textContaining('Ai făcut „Citit” azi'),
          findsOneWidget,
        );
      },
    );
  });
}
