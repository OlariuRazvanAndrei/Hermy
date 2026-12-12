// Smoke test: the app builds and the four tabs are there.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hermes_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('the app shows the four tabs', (WidgetTester tester) async {
    // A returning user: the onboarding was already seen.
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    await tester.pumpWidget(const HermesApp());
    // One frame for the start gate to read the phone's storage.
    await tester.pump();
    // Let the simulated ApiService delays and entrance animations start cleanly.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Goluri'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Screen time'), findsOneWidget);
  });
}
