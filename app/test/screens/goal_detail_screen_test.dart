import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/screens/goal_detail_screen.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

Future<Goal> _demoGoal(
  WidgetTester tester,
  ApiService api,
  String title,
) async {
  final goals = await tester.runAsync(api.getGoals);
  return goals!.firstWhere((goal) => goal.title == title);
}

void main() {
  group('GoalDetailScreen (demo mode)', () {
    testWidgets('activity goal shows progress, streak, calendar and check-in', (
      tester,
    ) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final goal = await _demoGoal(tester, api, 'Citit');

      await tester.pumpWidget(MaterialApp(home: GoalDetailScreen(goal: goal)));
      await pumpUntilLoaded(tester);

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.textContaining('Serie:'), findsOneWidget);
      expect(find.text('Decembrie 2026'), findsOneWidget);
      expect(find.text('Am făcut azi'), findsOneWidget);
      expect(find.text("N-am făcut azi"), findsOneWidget);
    });

    testWidgets('"Am făcut azi" saves the check-in and updates progress', (
      tester,
    ) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final goal = await _demoGoal(tester, api, 'Citit');

      await tester.pumpWidget(MaterialApp(home: GoalDetailScreen(goal: goal)));
      await pumpUntilLoaded(tester);
      expect(find.text('44%'), findsNothing);

      await tester.enterText(find.byType(TextField), 'două capitole');
      await tester.tap(find.text('Am făcut azi'));
      await pumpUntilLoaded(tester);

      expect(find.text('44%'), findsOneWidget);
      expect(find.text('Am făcut azi (bifat)'), findsOneWidget);
    });

    testWidgets('screen limit goal has no manual check-in', (tester) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final goal = await _demoGoal(tester, api, 'Max 60 min Instagram');

      await tester.pumpWidget(MaterialApp(home: GoalDetailScreen(goal: goal)));
      await pumpUntilLoaded(tester);

      expect(find.text('Am făcut azi'), findsNothing);
      expect(find.textContaining('Azi:'), findsOneWidget);
    });
  });
}
