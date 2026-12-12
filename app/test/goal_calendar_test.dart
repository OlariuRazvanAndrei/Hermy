import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/widgets/goal_calendar.dart';
import 'package:material_ui/material_ui.dart';

final _today = DateTime(2026, 12, 12);

Future<void> _pumpCalendar(
  WidgetTester tester, {
  required Set<DateTime> doneDays,
  bool reduceMotion = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: Scaffold(
            body: GoalCalendar(
              doneDays: doneDays,
              today: _today,
              firstDay: DateTime(2026, 12, 2),
            ),
          ),
        ),
      ),
    ),
  );
}

CalendarDayPainter _painterOf(WidgetTester tester, int day) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byKey(ValueKey(DateTime(2026, 12, day))),
      matching: find.byType(CustomPaint),
    ),
  );
  return paint.painter! as CalendarDayPainter;
}

Set<DateTime> _december(Iterable<int> days) => {
  for (final day in days) DateTime(2026, 12, day),
};

void main() {
  testWidgets('a done day has a sprout that grows with the streak', (
    tester,
  ) async {
    await _pumpCalendar(tester, doneDays: _december([4, 5, 6, 7, 8, 9, 10]));
    await tester.pumpAndSettle();

    expect(_painterOf(tester, 4).streak, 1);
    expect(_painterOf(tester, 4).hasSprout, isTrue);
    expect(_painterOf(tester, 4).hasFlower, isFalse);
    expect(_painterOf(tester, 10).streak, 7);
    expect(_painterOf(tester, 10).hasFlower, isTrue);
    expect(find.bySemanticsLabel('8 decembrie, bifat, seria 5 zile'), findsOne);
  });

  testWidgets('the vine stays on its week row', (tester) async {
    // 6 December 2026 is a Sunday, 7 December a Monday.
    await _pumpCalendar(tester, doneDays: _december([5, 6, 7]));

    expect(_painterOf(tester, 5).joinsNext, isTrue);
    expect(_painterOf(tester, 6).joinsPrevious, isTrue);
    expect(_painterOf(tester, 6).joinsNext, isFalse);
    expect(_painterOf(tester, 7).joinsPrevious, isFalse);
  });

  testWidgets('only today has the ring', (tester) async {
    await _pumpCalendar(tester, doneDays: _december([10]));

    expect(_painterOf(tester, 12).isToday, isTrue);
    expect(_painterOf(tester, 11).isToday, isFalse);
    expect(find.bySemanticsLabel('12 decembrie, azi'), findsOne);
  });

  testWidgets('missed days are only past days since the start', (tester) async {
    await _pumpCalendar(tester, doneDays: _december([10]));

    expect(_painterOf(tester, 11).isMissed, isTrue);
    expect(_painterOf(tester, 1).isMissed, isFalse);
    expect(_painterOf(tester, 12).isMissed, isFalse);
    expect(_painterOf(tester, 13).isMissed, isFalse);
    expect(find.bySemanticsLabel('11 decembrie, ratat'), findsOne);
    expect(find.bySemanticsLabel('13 decembrie, viitor'), findsOne);
  });

  testWidgets('with no marked day at all, nothing reads as missed', (
    tester,
  ) async {
    await _pumpCalendar(tester, doneDays: const {});

    expect(_painterOf(tester, 11).isMissed, isFalse);
  });

  testWidgets('sprouts rise once on entry', (tester) async {
    await _pumpCalendar(tester, doneDays: _december([10]));
    expect(_painterOf(tester, 10).growth.value, 0);

    await tester.pumpAndSettle();

    expect(_painterOf(tester, 10).growth.value, 1);
  });

  testWidgets('reduce motion shows the sprouts without animation', (
    tester,
  ) async {
    await _pumpCalendar(tester, doneDays: _december([10]), reduceMotion: true);

    expect(_painterOf(tester, 10).growth.value, 1);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
