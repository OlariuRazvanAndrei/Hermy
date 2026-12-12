import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/main.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  late GoldenFileComparator previousComparator;

  setUpAll(() async {
    await loadFlutterMaterialFonts();
    previousComparator = goldenFileComparator;
    if (previousComparator is LocalFileComparator) {
      final base = (previousComparator as LocalFileComparator).basedir;
      goldenFileComparator = TolerantGoldenFileComparator(
        base.resolve('goldens_test.dart'),
        precisionTolerance: 0.02,
      );
    }
  });

  tearDownAll(() {
    goldenFileComparator = previousComparator;
  });

  Future<void> pumpApp(WidgetTester tester, {String? tabLabel}) async {
    useDemoEnvironment();
    setPhoneViewport(tester, devicePixelRatio: 2.0);

    await tester.pumpWidget(const HermesApp());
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

  group('Golden screenshots (demo mode, 412x915 light theme)', () {
    testWidgets('Acasă', (tester) async {
      await pumpApp(tester);
      await expectLater(
        find.byType(HermesApp),
        matchesGoldenFile('../goldens/acasa.png'),
      );
    });

    testWidgets('Goluri', (tester) async {
      await pumpApp(tester, tabLabel: 'Goluri');
      await expectLater(
        find.byType(HermesApp),
        matchesGoldenFile('../goldens/goluri.png'),
      );
    });

    testWidgets('Chat', (tester) async {
      await pumpApp(tester, tabLabel: 'Chat');
      await expectLater(
        find.byType(HermesApp),
        matchesGoldenFile('../goldens/chat.png'),
      );
    });

    testWidgets('Screen time', (tester) async {
      await pumpApp(tester, tabLabel: 'Screen time');
      await expectLater(
        find.byType(HermesApp),
        matchesGoldenFile('../goldens/screen-time.png'),
      );
    });
  });
}
