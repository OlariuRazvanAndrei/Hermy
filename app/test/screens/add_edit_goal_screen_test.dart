import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/screens/add_edit_goal_screen.dart';
import 'package:hermes_app/services/api_service.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

/// Opens the form from a button, like the Goals screen will, and records
/// what the form returned when it closed.
Future<List<bool>> _pumpOpener(WidgetTester tester, {Goal? goal}) async {
  final results = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              results.add(await AddEditGoalScreen.open(context, goal: goal)),
          child: const Text('deschide'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('deschide'));
  await tester.pumpAndSettle();
  return results;
}

/// The demo API waits on a real timer, which never fires inside the fake
/// clock of a widget test, so read the goals with real async.
Future<List<Goal>> _goals(WidgetTester tester, ApiService api) async =>
    (await tester.runAsync(api.getGoals))!;

/// The form grew taller than the phone viewport, so lazy list items below the
/// fold must be scrolled into view before tapping.
Future<void> _tapScrolling(WidgetTester tester, String text) async {
  await tester.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text(text));
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  group('AddEditGoalScreen', () {
    testWidgets('creates an activity goal without touching the chat', (
      tester,
    ) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final before = (await _goals(tester, api)).length;
      final results = await _pumpOpener(tester);

      await tester.enterText(_field('Titlu'), 'Alergat');
      await tester.enterText(_field('Minute pe sesiune'), '30');
      await tester.enterText(_field('Țintă'), '10');
      await tester.tap(find.text('Adaugă golul'));
      await tester.pumpAndSettle();

      expect(results, [true]);
      final goals = await _goals(tester, api);
      expect(goals.length, before + 1);
      final created = goals.firstWhere((goal) => goal.title == 'Alergat');
      expect(created.type, GoalType.activity);
      expect(created.minutes, 30);
      expect(created.target, 10);
      expect(created.unit, 'zile');
      expect(created.app, isNull);
      expect(created.endDate, isNull);
    });

    testWidgets('screen limit requires an app and keeps the form open', (
      tester,
    ) async {
      useDemoEnvironment();
      setPhoneViewport(tester);
      final results = await _pumpOpener(tester);

      await tester.tap(find.text('Limită de ecran'));
      await tester.pumpAndSettle();
      await tester.enterText(_field('Titlu'), 'Max 30 min TikTok');
      await tester.enterText(_field('Limită pe zi (minute)'), '30');
      await tester.enterText(_field('Țintă'), '7');
      await _tapScrolling(tester, 'Adaugă golul');
      await tester.pumpAndSettle();

      expect(results, isEmpty);
      expect(find.text('Completează câmpul'), findsOneWidget);

      await _tapScrolling(tester, 'TikTok');
      await _tapScrolling(tester, 'Adaugă golul');
      await tester.pumpAndSettle();
      expect(results, [true]);
    });

    testWidgets('deletes a goal only after the dialog is confirmed', (
      tester,
    ) async {
      final api = useDemoEnvironment();
      setPhoneViewport(tester);
      final goal = (await _goals(tester, api)).first;
      final results = await _pumpOpener(tester, goal: goal);

      expect(find.text('Editează golul'), findsOneWidget);
      await tester.tap(find.byTooltip('Șterge golul'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Renunță'));
      await tester.pumpAndSettle();
      expect((await _goals(tester, api)).any((g) => g.id == goal.id), isTrue);
      expect(results, isEmpty);

      await tester.tap(find.byTooltip('Șterge golul'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Șterge'));
      await tester.pumpAndSettle();
      expect((await _goals(tester, api)).any((g) => g.id == goal.id), isFalse);
      expect(results, [true]);
    });

    testWidgets('free text fills the form but does not save it', (tester) async {
      final api = useDemoEnvironment();
      final before = (await _goals(tester, api)).length;
      final results = await _pumpOpener(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'Spune-i lui Hermi ce vrei'),
        'vreau la sală 20 de zile',
      );
      await tester.tap(find.text('Completează cu AI'));
      await tester.runAsync(() => Future.delayed(const Duration(seconds: 1)));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Vreau la sală 20 de zile'),
          findsOneWidget);
      expect(find.widgetWithText(TextFormField, '20'), findsOneWidget);
      expect((await _goals(tester, api)).length, before);
      expect(results, isEmpty);
    });
  });
}
