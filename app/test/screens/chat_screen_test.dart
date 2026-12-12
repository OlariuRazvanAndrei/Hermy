import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/screens/chat_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  group('ChatScreen (demo mode)', () {
    testWidgets('displays initial demo conversation and input bar', (
      tester,
    ) async {
      useDemoEnvironment();
      setPhoneViewport(tester);

      await tester.pumpWidget(const MaterialApp(home: ChatScreen()));
      await pumpUntilLoaded(tester);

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
      expect(find.text('Scrie-i mascotei...'), findsOneWidget);
      expect(find.byIcon(Icons.send), findsOneWidget);
    });

    testWidgets('answering "da" during check-in ticks Citit and excites mascot', (
      tester,
    ) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final checkinRequests = ValueNotifier<int>(0);
      addTearDown(checkinRequests.dispose);

      await tester.pumpWidget(
        MaterialApp(home: ChatScreen(checkinRequests: checkinRequests)),
      );
      await pumpUntilLoaded(tester);

      // Start the daily check-in (same trigger as long-pressing the mascot).
      checkinRequests.value++;
      await pumpUntilLoaded(tester, steps: 8);

      expect(find.text('Check-in acum'), findsOneWidget);
      expect(
        find.text('Hai la check-in! Ai făcut „Citit” azi (20 min)? Răspunde da sau nu.'),
        findsOneWidget,
      );

      // Reply "da" through the input field and send button.
      await tester.enterText(find.byType(TextField), 'da');
      await tester.tap(find.byIcon(Icons.send));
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
  });
}
