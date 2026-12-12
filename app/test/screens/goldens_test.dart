@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

final bool _isRunningInCi = (Platform.environment['CI'] ?? '').isNotEmpty &&
    Platform.environment['CI'] != 'false';

void main() {
  setUpAll(() async {
    await loadAppFonts();
  });

  Future<void> pumpApp(WidgetTester tester, {String? tabLabel}) async {
    useDemoEnvironment();
    setPhoneViewport(tester, devicePixelRatio: 2.0);
    // Keep the animated mascot at a deterministic resting frame (eyes open).
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );

    await tester.pumpWidget(const HermesApp());
    // Let AppGate read onboarding_done from SharedPreferences.
    await tester.pump();
    await pumpUntilLoaded(tester);
    await tester.pumpAndSettle();

    if (tabLabel != null) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tabLabel),
        ),
      );
      await tester.pumpAndSettle();
    }
  }

  group(
    'Golden screenshots (demo mode, 412x915 light theme)',
    skip: _isRunningInCi
        ? 'Skipped in CI (Windows vs Linux font rendering differences)'
        : false,
    () {
      testWidgets('Acasă', tags: 'golden', (tester) async {
        await pumpApp(tester);
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/acasa.png'),
        );
      });

      testWidgets('Goluri', tags: 'golden', (tester) async {
        await pumpApp(tester, tabLabel: 'Goluri');
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/goluri.png'),
        );
      });

      testWidgets('Chat', tags: 'golden', (tester) async {
        await pumpApp(tester, tabLabel: 'Chat');
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/chat.png'),
        );
      });

      testWidgets('Screen time', tags: 'golden', (tester) async {
        await pumpApp(tester, tabLabel: 'Screen time');
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/screen-time.png'),
        );
      });
    },
  );
}
