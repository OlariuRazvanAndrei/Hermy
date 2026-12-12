import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hermes_app/main.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/screens/login_screen.dart';
import 'package:hermes_app/screens/onboarding_screen.dart';
import 'package:hermes_app/services/auth_service.dart';
import 'package:hermes_app/widgets/mascot_view.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService.instance.useFakeAccounts(delay: Duration.zero);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> fillAndSubmit(WidgetTester tester, String email, String password,
      String button) async {
    await tester.enterText(field('Email'), email);
    await tester.enterText(field('Parolă'), password);
    await tester.tap(find.text(button));
    await settle(tester);
  }

  MascotView mascot(WidgetTester tester) =>
      tester.widget<MascotView>(find.byType(MascotView));

  group('fake accounts', () {
    test('sign in, sign out, errors in Romanian', () async {
      final auth = AuthService.instance;
      expect(auth.isEnabled, isTrue);
      expect(auth.isSignedIn, isFalse);

      await expectLater(
        auth.signIn(email: FakeAccounts.demoEmail, password: 'gresita'),
        throwsA(isA<AuthFailure>()
            .having((e) => e.message, 'message', 'Email sau parolă greșită.')),
      );

      await auth.signIn(email: FakeAccounts.demoEmail, password: FakeAccounts.demoPassword);
      expect(auth.isSignedIn, isTrue);
      expect(auth.email, FakeAccounts.demoEmail);
      expect(auth.accessToken, isNotNull);

      await auth.signOut();
      expect(auth.isSignedIn, isFalse);
      expect(auth.accessToken, isNull);
    });

    test('no internet and email confirmation are explained', () async {
      final auth = AuthService.instance;
      await expectLater(
        auth.signIn(email: 'offline@hermes.ro', password: 'parola123'),
        throwsA(isA<AuthFailure>().having((e) => e.message, 'message',
            contains('Verifică internetul'))),
      );
      await expectLater(
        auth.signUp(email: 'confirm@hermes.ro', password: 'parola123'),
        throwsA(isA<AuthFailure>().having((e) => e.message, 'message',
            contains('email de confirmare'))),
      );
      expect(auth.isSignedIn, isFalse);
    });
  });

  group('login screen', () {
    testWidgets('a wrong password clouds the sky and says why', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.tap(find.text('Am deja cont'));
      await settle(tester);
      expect(mascot(tester).state, MascotState.happy);

      await fillAndSubmit(tester, FakeAccounts.demoEmail, 'gresita', 'Intră în cont');

      expect(find.text('Email sau parolă greșită.'), findsOneWidget);
      expect(mascot(tester).state, MascotState.sad);
      expect(AuthService.instance.isSignedIn, isFalse);
    });

    testWidgets('the mascot closes its eyes on the password field', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.tap(field('Parolă'));
      await settle(tester);
      expect(mascot(tester).expression, MascotExpression.shy);

      await tester.tap(field('Email'));
      await settle(tester);
      expect(mascot(tester).expression, MascotExpression.listening);
    });

    testWidgets('a new account goes login → onboarding → Goluri', (tester) async {
      await tester.pumpWidget(const HermesApp());
      await settle(tester);
      expect(find.byType(LoginScreen), findsOneWidget);

      await fillAndSubmit(tester, 'nou@hermes.ro', 'parola123', 'Creează contul');
      expect(AuthService.instance.isSignedIn, isTrue);
      expect(find.byType(OnboardingScreen), findsOneWidget);

      await tester.tap(find.text('Sari peste'));
      await settle(tester);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, 1);
    });
  });
}
