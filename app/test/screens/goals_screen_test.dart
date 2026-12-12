import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/screens/add_edit_goal_screen.dart';
import 'package:hermes_app/screens/goals_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  group('GoalsScreen (demo mode)', () {
    testWidgets(
      'displays demo activity goals with check-in buttons and automatic Instagram limit',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const MaterialApp(home: GoalsScreen()));
        await pumpUntilLoaded(tester);

        expect(find.text('Sală'), findsOneWidget);
        expect(find.text('1h pe sesiune · 16 sesiuni'), findsOneWidget);

        expect(find.text('Citit'), findsOneWidget);
        expect(find.text('20 min pe sesiune · 25 zile'), findsOneWidget);

        expect(find.text('Max 60 min Instagram'), findsOneWidget);
        expect(
          find.text('Limită 1h pe zi · com.instagram.android'),
          findsOneWidget,
        );
        expect(
          find.text('Se verifică automat din screen time.'),
          findsOneWidget,
        );

        expect(find.text('Activitate'), findsNWidgets(2));
        expect(find.text('Limită de ecran'), findsOneWidget);
        expect(find.text('Bifat azi'), findsOneWidget);
        expect(find.text('Bifează azi'), findsOneWidget);
        expect(find.text('Gol nou'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping "Bifează azi" on Citit updates Home mascot to excited and Citit to 44%',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const HermesApp());
        // Let AppGate read onboarding_done from SharedPreferences.
        await tester.pump();
        await pumpUntilLoaded(tester);

        // Switch to Goluri tab.
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Goluri'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final cititCard = find.ancestor(
          of: find.text('Citit'),
          matching: find.byType(Card),
        );
        expect(cititCard, findsOneWidget);

        final tickButton = find.descendant(
          of: cititCard,
          matching: find.text('Bifează azi'),
        );
        await tester.tap(tickButton);
        await pumpUntilLoaded(tester);

        expect(
          find.textContaining('20 de minute pentru tine azi'),
          findsOneWidget,
        );

        // Switch back to Acasă tab and verify live stats update.
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Acasă'),
          ),
        );
        await pumpUntilLoaded(tester);

        expect(mascotIn(MascotState.excited), findsOneWidget);
        expect(find.text('44% din țintă · serie 6 zile'), findsOneWidget);
      },
    );
    testWidgets('"Gol nou" opens the form and the saved goal shows up', (
      tester,
    ) async {
      useDemoEnvironment();
      setPhoneViewport(tester);
      await tester.pumpWidget(const MaterialApp(home: GoalsScreen()));
      await pumpUntilLoaded(tester);

      await tester.tap(find.text('Gol nou'));
      await pumpUntilLoaded(tester);
      expect(find.byType(AddEditGoalScreen), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Titlu'),
        'Alergat',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Minute pe sesiune'),
        '30',
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Țintă'), '10');
      await tester.tap(find.text('Adaugă golul'));
      await pumpUntilLoaded(tester);

      expect(find.byType(AddEditGoalScreen), findsNothing);
      // New goals go to the end of the list, below the fold.
      await tester.scrollUntilVisible(
        find.text('Alergat'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Alergat'), findsOneWidget);
    });

    testWidgets('editing a goal can delete it after confirmation', (
      tester,
    ) async {
      useDemoEnvironment();
      setPhoneViewport(tester);
      await tester.pumpWidget(const MaterialApp(home: GoalsScreen()));
      await pumpUntilLoaded(tester);

      final salaCard = find.ancestor(
        of: find.text('Sală'),
        matching: find.byType(Card),
      );
      await tester.tap(
        find.descendant(
          of: salaCard,
          matching: find.byTooltip('Editează golul'),
        ),
      );
      await pumpUntilLoaded(tester);
      expect(find.text('Editează golul'), findsOneWidget);

      await tester.tap(find.byTooltip('Șterge golul'));
      await pumpUntilLoaded(tester);
      await tester.tap(find.text('Șterge'));
      await pumpUntilLoaded(tester);

      expect(find.byType(AddEditGoalScreen), findsNothing);
      expect(find.text('Sală'), findsNothing);
      expect(find.text('Citit'), findsOneWidget);
    });
  });
}
