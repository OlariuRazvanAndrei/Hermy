import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_app/main_playground.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/screens/login_screen.dart';
import 'package:hermes_app/services/auth_service.dart';
import 'package:hermes_app/widgets/mascot_habitat.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService.instance.useFakeAccounts(delay: Duration.zero);
  });

  testWidgets('the Laborator switches the mascot between every state',
      (tester) async {
    await tester.pumpWidget(const PlaygroundApp());
    await tester.pump();
    for (final state in MascotState.values) {
      await tester.tap(find.widgetWithText(ChoiceChip, state.label));
      await tester.pump(const Duration(milliseconds: 700));
      final habitat = tester.widget<MascotHabitat>(find.byType(MascotHabitat));
      expect(habitat.state, state);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the Laborator opens the fake login and closes it on success',
      (tester) async {
    await tester.pumpWidget(const PlaygroundApp());
    await tester.pump();
    final open = find.text('Deschide ecranul de login');
    await tester.scrollUntilVisible(open, 300);
    await tester.tap(open);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.text('Am deja cont'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), FakeAccounts.demoEmail);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Parolă'), FakeAccounts.demoPassword);
    await tester.tap(find.text('Intră în cont'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Login reușit: ${FakeAccounts.demoEmail}'), findsOneWidget);
    expect(find.text('Conectat: ${FakeAccounts.demoEmail}', skipOffstage: false),
        findsOneWidget);
  });
}
