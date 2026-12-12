import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/widgets/mascot_painter.dart';
import 'package:hermes_app/widgets/mascot_view.dart';

void main() {
  testWidgets('every state and expression draws without errors', (tester) async {
    for (final state in MascotState.values) {
      for (final expression in MascotExpression.values) {
        await tester.pumpWidget(MaterialApp(
          home: MascotView(state: state, expression: expression, message: 'Salut'),
        ));
        // Let the idle loop run through breathing, blinking and extras.
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('a tap makes it react and still calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: MascotView(state: MascotState.neutral, onTap: () => taps++),
    ));
    await tester.tap(find.byType(MascotView));
    await tester.pump(const Duration(milliseconds: 100));
    final painter = tester
        .widget<CustomPaint>(find.descendant(
            of: find.byType(MascotView), matching: find.byType(CustomPaint)))
        .painter as MascotPainter;
    expect(painter.expression, MascotExpression.poked);
    expect(taps, 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('screen readers hear the state in Romanian', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MascotView(state: MascotState.sleepy, animated: false),
    ));
    expect(find.bySemanticsLabel('Mascota: adormită'), findsOneWidget);
  });

  test('gloomy states are greyer than happy ones', () {
    final happy = HSVColor.fromColor(MascotPainter.bodyColorFor(MascotState.happy));
    final sad = HSVColor.fromColor(MascotPainter.bodyColorFor(MascotState.sad));
    expect(sad.saturation, lessThan(happy.saturation));
  });
}
