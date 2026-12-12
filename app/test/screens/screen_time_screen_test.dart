import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/screens/screen_time_screen.dart';
import 'package:hermes_app/services/notification_service.dart';
import 'package:hermes_app/theme.dart';
import 'package:hermes_app/widgets/demo_label.dart';
import 'package:hermes_app/widgets/screen_time_chart.dart';
import 'package:hermes_app/widgets/stat_card.dart';
import 'package:material_ui/material_ui.dart';

import 'screen_test_helpers.dart';

void main() {
  group('ScreenTimeScreen (demo mode)', () {
    testWidgets(
      'displays demo badge, totals, Instagram 42/60 limit, 7-day chart with baseline and top apps',
      (tester) async {
        useDemoEnvironment();
        setPhoneViewport(tester);

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const ScreenTimeScreen(),
          ),
        );
        await pumpUntilLoaded(tester);

        expect(find.byType(DemoLabel), findsOneWidget);
        expect(find.text('Date demo'), findsOneWidget);

        // Totals
        final totalCard = find.widgetWithText(StatCard, 'Total azi');
        expect(totalCard, findsOneWidget);
        expect(
          find.descendant(of: totalCard, matching: find.text('3h')),
          findsOneWidget,
        );

        final reclaimedCard = find.widgetWithText(StatCard, 'Timp recâștigat');
        expect(reclaimedCard, findsOneWidget);
        expect(
          find.descendant(of: reclaimedCard, matching: find.text('2h')),
          findsOneWidget,
        );

        // Limits section
        expect(find.text('Limite'), findsOneWidget);
        expect(find.text('Max 60 min Instagram'), findsOneWidget);
        expect(find.text('42 din 60 min'), findsOneWidget);

        // 7-day fl_chart bar chart with baseline reference (anchored at 2026-12-12, Saturday)
        expect(find.text('Ultimele 7 zile'), findsOneWidget);
        expect(find.byType(ScreenTimeWeekChart), findsOneWidget);
        final barChart = tester.widget<BarChart>(find.byType(BarChart));
        expect(barChart.data.barGroups, hasLength(7));
        expect(barChart.data.extraLinesData.horizontalLines, hasLength(1));
        expect(barChart.data.extraLinesData.horizontalLines.single.y, 300);
        expect(find.text('Azi'), findsAtLeastNWidgets(1));
        expect(find.text('Lu'), findsOneWidget);
        expect(find.text('Vi'), findsOneWidget);

        // Top apps today
        await tester.scrollUntilVisible(
          find.text('Chrome'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Top aplicații azi'), findsOneWidget);
        expect(find.text('Instagram'), findsOneWidget);
        expect(find.text('42 min'), findsOneWidget);
        expect(find.text('TikTok'), findsOneWidget);
        expect(find.text('YouTube'), findsOneWidget);
        expect(find.text('41 min'), findsNWidgets(2));
        expect(find.text('WhatsApp'), findsOneWidget);
        expect(find.text('Chrome'), findsOneWidget);
        expect(find.text('28 min'), findsNWidgets(2));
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

        await tester.pumpWidget(
          MaterialApp(
            theme: buildHermesTheme(),
            home: const ScreenTimeScreen(),
          ),
        );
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
