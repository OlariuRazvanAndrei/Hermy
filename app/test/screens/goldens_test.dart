@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:hermes_app/services/appearance_service.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

final bool _isRunningInCi = (Platform.environment['CI'] ?? '').isNotEmpty &&
    Platform.environment['CI'] != 'false';

void main() {
  setUpAll(() async {
    await loadAppFonts();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    String? tabLabel,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    useDemoEnvironment();
    AppearanceService.instance.mode.value = themeMode;
    setPhoneViewport(tester, devicePixelRatio: 2.0);
    // Keep the animated mascot at a deterministic resting frame (eyes open).
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );

    await tester.pumpWidget(const HermesApp());
    // Ensure the hamster WebP asset is decoded before the very first golden capture.
    await tester.runAsync(() async {
      final element = tester.element(find.byType(HermesApp));
      await precacheImage(
        const AssetImage('lib/assets/mascot/happy.webp'),
        element,
      );
    });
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

      testWidgets('Chat (tastatură deschisă)', tags: 'golden', (tester) async {
        await pumpApp(tester, tabLabel: 'Chat');
        await tester.tap(find.byType(TextField));
        await tester.pump();
        tester.view.viewInsets = FakeViewPadding(
          bottom: 300 * tester.view.devicePixelRatio,
        );
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/chat-keyboard.png'),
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

  group(
    'Golden screenshots (demo mode, 412x915 dark theme)',
    skip: _isRunningInCi
        ? 'Skipped in CI (Windows vs Linux font rendering differences)'
        : false,
    () {
      testWidgets('Acasă (noapte)', tags: 'golden', (tester) async {
        await pumpApp(tester, themeMode: ThemeMode.dark);
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/acasa-dark.png'),
        );
      });

      testWidgets('Goluri (noapte)', tags: 'golden', (tester) async {
        await pumpApp(tester, tabLabel: 'Goluri', themeMode: ThemeMode.dark);
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/goluri-dark.png'),
        );
      });

      testWidgets('Chat (noapte)', tags: 'golden', (tester) async {
        await pumpApp(tester, tabLabel: 'Chat', themeMode: ThemeMode.dark);
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/chat-dark.png'),
        );
      });

      testWidgets('Screen time (noapte)', tags: 'golden', (tester) async {
        await pumpApp(
          tester,
          tabLabel: 'Screen time',
          themeMode: ThemeMode.dark,
        );
        await expectLater(
          find.byType(HermesApp),
          matchesGoldenFile('../goldens/screen-time-dark.png'),
        );
      });
    },
  );
}
