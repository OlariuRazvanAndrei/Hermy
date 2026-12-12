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
      'displays demo badge, typographic summary, Instagram 42/60 limit, 7-day glass jar chart with tooltip and top apps',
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

        // Typographic header directly on the warm background (no StatCard boxes).
        expect(find.byType(StatCard), findsNothing);
        expect(find.text('Total azi'), findsNothing);
        expect(find.text('3h'), findsOneWidget);
        expect(find.text('pe ecran azi'), findsOneWidget);
        expect(
          find.textContaining(
            'Față de media ta de 5h, ai recâștigat 2h',
            findRichText: true,
          ),
          findsOneWidget,
        );

        // Limits section
        expect(find.text('Limite'), findsOneWidget);
        expect(find.text('Max 60 min Instagram'), findsOneWidget);
        expect(find.text('42 din 60 min'), findsOneWidget);

        // 7-day CustomPainter glass-jar chart for reclaimed time (anchored at 2026-12-12, Saturday)
        // Sits directly on the warm background without a Card box around it.
        expect(find.text('Timp recâștigat, ultimele 7 zile'), findsOneWidget);
        expect(find.byType(ScreenTimeWeekChart), findsOneWidget);
        final chart = find.byType(ScreenTimeWeekChart);
        expect(
          find.descendant(of: chart, matching: find.byType(Card)),
          findsNothing,
        );
        expect(
          find.descendant(of: chart, matching: find.text('Media 5h')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: chart,
            matching: find.text(
              'Înălțimea borcanului = timpul recâștigat în ziua aceea',
            ),
          ),
          findsOneWidget,
        );
        final chartState = tester.state<ScreenTimeWeekChartState>(chart);
        // Y axis goes up to the best day rounded to whole hours (2h):
        // 30m -> 0.25, 2h -> 1.0; each jar is as tall as its plant.
        expect(ScreenTimeWeekChartState.axisMaxMinutesFor(120), 120);
        expect(chartState.dayRatios.first, closeTo(0.25, 0.001));
        expect(chartState.dayRatios.last, closeTo(1.0, 0.001));
        expect(find.descendant(of: chart, matching: find.text('Du')), findsOneWidget);
        expect(find.descendant(of: chart, matching: find.text('Lu')), findsOneWidget);
        expect(find.descendant(of: chart, matching: find.text('Vi')), findsOneWidget);
        expect(find.descendant(of: chart, matching: find.text('Azi')), findsAtLeastNWidgets(1));
        expect(find.descendant(of: chart, matching: find.text('30m')), findsOneWidget);
        expect(find.descendant(of: chart, matching: find.text('1h 50m')), findsOneWidget);
        expect(find.descendant(of: chart, matching: find.text('2h')), findsOneWidget);

        // Tap Friday column -> tooltip shows both screen time and reclaimed time.
        await tester.tap(find.descendant(of: chart, matching: find.text('Vi')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Screen time: 3h 10m · Recâștigat: 1h 50m'),
          findsOneWidget,
        );

        // Tap Today column -> tooltip updates to today's values.
        await tester.tap(find.descendant(of: chart, matching: find.text('2h')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Screen time: 3h · Recâștigat: 2h'),
          findsOneWidget,
        );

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
