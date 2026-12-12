import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_app/config.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/screens/onboarding_screen.dart';
import 'package:hermes_app/services/auth_service.dart';
import 'package:hermes_app/services/daily_checkin_service.dart';
import 'package:hermes_app/services/onboarding_service.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('the mascot introduces itself in three pages', (tester) async {
    var done = false;
    await tester.pumpWidget(MaterialApp(
      home: OnboardingScreen(onDone: () => done = true),
    ));
    await settle(tester);
    expect(find.text('Salut! Eu sunt $kMascotName.'), findsOneWidget);

    await tester.tap(find.text('Mai departe'));
    await settle(tester);
    expect(find.text('Simt cât stai pe telefon'), findsOneWidget);

    await tester.tap(find.text('Mai departe'));
    await settle(tester);
    expect(find.text('Vin pe la tine o dată pe zi'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('Sari peste'), findsNothing);

    await tester.tap(find.text('Hai să începem!'));
    await settle(tester);
    expect(done, isTrue);
    expect((await DailyCheckinService.instance.loadSettings()).enabled, isTrue);
  });

  testWidgets('a new user lands on Goluri after the onboarding', (tester) async {
    await tester.pumpWidget(const HermesApp());
    await settle(tester);
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Sari peste'));
    await settle(tester);
    expect(find.byType(OnboardingScreen), findsNothing);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
    expect(await OnboardingService.instance.isDone(), isTrue);
  });

  test('Supabase errors are shown in Romanian', () {
    expect(messageForAuthError('Invalid login credentials'),
        'Email sau parolă greșită.');
    expect(messageForAuthError('User already registered'),
        'Există deja un cont cu acest email. Intră în cont.');
    expect(messageForAuthError('Something odd'), 'Nu a mers. Mai încearcă.');
  });
}
