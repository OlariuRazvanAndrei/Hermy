import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/models/stats.dart';
import 'package:hermes_app/services/home_widget_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('update does not throw when there is no widget (tests, desktop)', () async {
    const stats = Stats(
      mascotState: MascotState.happy,
      mascotMessage: '',
      streakDays: 1,
      screenTimeTodayMinutes: 95,
      baselineMinutes: 120,
      reclaimedMinutes: 25,
      investedMinutes: 30,
      goals: [],
    );
    await HomeWidgetService.instance.update(stats);
  });
}
