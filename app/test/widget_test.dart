// Smoke test: the app builds and the four tabs are there.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_app/main.dart';

void main() {
  testWidgets('the app shows the four tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const HermesApp());
    // Let the simulated ApiService delays finish.
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Goluri'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Screen time'), findsOneWidget);
  });
}
