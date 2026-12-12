import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/config.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/screens/chat_screen.dart';
import 'package:hermes_app/theme.dart';
import 'package:hermes_app/widgets/mascot_habitat.dart';
import 'package:hermes_app/widgets/mascot_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'screen_test_helpers.dart';

void main() {
  group('ChatScreen (demo mode)', () {
    testWidgets('displays mascot, initial demo conversation and input bar', (
      tester,
    ) async {
      useDemoEnvironment();
      setPhoneViewport(tester);

      await tester.pumpWidget(
        MaterialApp(theme: buildHermesTheme(), home: const ChatScreen()),
      );
      await pumpUntilLoaded(tester);

      expect(mascotIn(MascotState.happy), findsOneWidget);
      expect(
        find.text(
          'Salut! Azi ai stat cu 120 de minute mai puțin pe telefon '
          'decât de obicei. Ce faci cu timpul ăsta?',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Am fost la sală dimineață, diseară citesc'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Perfect! Sala e deja bifată. Spune-mi când termini și cartea.',
        ),
        findsOneWidget,
      );
      expect(find.text('Check-in'), findsOneWidget);
      expect(find.text('Scrie-i lui $kMascotName'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is PhosphorIcon && w.icon == PhosphorIconsDuotone.paperPlaneTilt,
        ),
        findsOneWidget,
      );
    });

    testWidgets('answering "da" during check-in ticks Citit and excites mascot', (
      tester,
    ) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final checkinRequests = ValueNotifier<int>(0);
      addTearDown(checkinRequests.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildHermesTheme(),
          home: ChatScreen(checkinRequests: checkinRequests),
        ),
      );
      await pumpUntilLoaded(tester);

      // Start the daily check-in (same trigger as long-pressing the mascot).
      checkinRequests.value++;
      await pumpUntilLoaded(tester, steps: 8);

      expect(find.text('Check-in acum'), findsOneWidget);
      expect(
        find.text(
          'Hai la check-in! Ai făcut „Citit” azi (20 min)? Răspunde da sau nu.',
        ),
        findsOneWidget,
      );

      // Reply "da" through the input field and send button.
      await tester.enterText(find.byType(TextField), 'da');
      await tester.tap(find.byTooltip('Trimite'));
      await pumpUntilLoaded(tester, steps: 8);

      expect(find.text('da'), findsOneWidget);
      expect(
        find.text('Bravo! Gata pe astăzi. Acum lasă telefonul jos!'),
        findsOneWidget,
      );

      final statsFuture = api.getStats();
      await pumpUntilLoaded(tester);
      final stats = await statsFuture;
      final citit = stats.goals.firstWhere((g) => g.title == 'Citit');
      expect(citit.doneToday, isTrue);
      expect(citit.percent, 44);
      expect(stats.mascotState, MascotState.excited);
    });

    testWidgets(
      'opening and closing the keyboard keeps MascotHabitat height and position unchanged',
      (tester) async {
        useDemoEnvironment();
        // Realistic portrait phone (Galaxy S22 class: 360x780 dp) with a tall
        // soft keyboard (~395 dp).
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(360, 780);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.view.resetViewInsets();
        });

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

        final initialHabitatSize = tester.getSize(habitatFinder);
        final initialHabitatRect = tester.getRect(habitatFinder);
        final initialMascotRect = tester.getRect(mascotFinder);
        final initialFieldBottom = tester.getBottomLeft(fieldFinder).dy;

        // Open and close the keyboard repeatedly: habitat height and position
        // must remain identical before, during and after every transition.
        for (var cycle = 0; cycle < 3; cycle++) {
          await tester.tap(fieldFinder);
          await tester.pump();

          for (final inset in const [110.0, 240.0, 340.0, 395.0]) {
            tester.view.viewInsets = FakeViewPadding(
              bottom: inset * tester.view.devicePixelRatio,
            );
            await tester.pump(const Duration(milliseconds: 40));

            expect(tester.getSize(habitatFinder).height, initialHabitatSize.height);
            expect(tester.getRect(habitatFinder), initialHabitatRect);
            expect(tester.getRect(mascotFinder), initialMascotRect);
            expect(tester.takeException(), isNull);
          }

          // The input field rises above the keyboard while the habitat stays still.
          expect(
            tester.getBottomLeft(fieldFinder).dy,
            lessThan(initialFieldBottom - 200),
          );

          // Dismiss focus and step the keyboard closed (simulating back / tap outside).
          FocusManager.instance.primaryFocus?.unfocus();
          for (final inset in const [260.0, 120.0, 0.0]) {
            tester.view.viewInsets = FakeViewPadding(
              bottom: inset * tester.view.devicePixelRatio,
            );
            await tester.pump(const Duration(milliseconds: 40));

            expect(tester.getSize(habitatFinder).height, initialHabitatSize.height);
            expect(tester.getRect(habitatFinder), initialHabitatRect);
            expect(tester.getRect(mascotFinder), initialMascotRect);
            expect(tester.takeException(), isNull);
          }

          // Extra frames after close to ensure no delayed bounce/animation.
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.getSize(habitatFinder).height, initialHabitatSize.height);
          expect(tester.getRect(habitatFinder), initialHabitatRect);
          expect(tester.getRect(mascotFinder), initialMascotRect);
        }
      },
    );

    testWidgets(
      'MascotHabitat applies height immediately without animating height changes',
      (tester) async {
        Widget buildHabitat(double height) => MaterialApp(
              theme: buildHermesTheme(),
              home: Scaffold(
                body: MascotHabitat(
                  state: MascotState.happy,
                  height: height,
                ),
              ),
            );

        await tester.pumpWidget(buildHabitat(240));
        expect(tester.getSize(find.byType(MascotHabitat)).height, 240);

        // Changing height takes effect on the very next frame (no 600 ms tween).
        await tester.pumpWidget(buildHabitat(200));
        expect(tester.getSize(find.byType(MascotHabitat)).height, 200);
      },
    );
  });
}
