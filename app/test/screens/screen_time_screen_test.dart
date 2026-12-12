import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/screens/screen_time_screen.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/widgets/demo_label.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  group('ScreenTimeScreen (demo mode)', () {
    testWidgets(
      'displays demo badge, totals, Instagram 42/60 limit, top apps and 7-day history',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(const MaterialApp(home: ScreenTimeScreen()));
        await pumpUntilLoaded(tester);

        expect(find.byType(DemoLabel), findsOneWidget);
        expect(find.text('Date demo'), findsOneWidget);

        // Totals
        expect(find.text('Total azi'), findsOneWidget);
        expect(find.text('3h'), findsAtLeastNWidgets(1));
        expect(find.text('Timp recâștigat'), findsOneWidget);
        expect(find.text('2h'), findsOneWidget);

        // Limits section
        expect(find.text('Limite'), findsOneWidget);
        expect(find.text('Max 60 min Instagram'), findsOneWidget);
        expect(find.text('42 din 60 min'), findsOneWidget);

        // Top apps today
        expect(find.text('Top aplicații azi'), findsOneWidget);
        expect(find.text('Instagram'), findsOneWidget);
        expect(find.text('42 min'), findsOneWidget);
        expect(find.text('TikTok'), findsOneWidget);
        expect(find.text('YouTube'), findsOneWidget);
        expect(find.text('41 min'), findsNWidgets(2));

        await tester.scrollUntilVisible(
          find.text('Chrome'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('WhatsApp'), findsOneWidget);
        expect(find.text('Chrome'), findsOneWidget);
        expect(find.text('28 min'), findsNWidgets(2));

        // Deterministic last 7 days anchored at 2026-12-12
        await tester.scrollUntilVisible(
          find.text('Azi, până acum'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Ultimele 7 zile'), findsOneWidget);
        expect(find.text('2026-12-06'), findsOneWidget);
        expect(find.text('2026-12-11'), findsOneWidget);
        expect(find.text('Azi, până acum'), findsOneWidget);
      },
    );

    testWidgets(
      'long press on Instagram limit triggers demo nudge without crashing',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        final shownBodies = <String>[];
        NotificationService.instance.onShowForTest = ({
          required int id,
          required String title,
          required String body,
          required String channelId,
        }) async {
          shownBodies.add(body);
        };

        await tester.pumpWidget(const MaterialApp(home: ScreenTimeScreen()));
        await pumpUntilLoaded(tester);

        final limitRow = find.text('Max 60 min Instagram');
        expect(limitRow, findsOneWidget);
        await tester.longPress(limitRow);
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(shownBodies, hasLength(1));
        expect(shownBodies.single, contains('Instagram'));
        expect(shownBodies.single, contains('18 min'));
      },
    );
  });
}
