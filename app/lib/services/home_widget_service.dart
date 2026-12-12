import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/stats.dart';

/// Pushes the numbers the Android home screen widget shows (mascot mood,
/// today's screen time, goals done today) and asks Android to redraw it.
///
/// The widget itself is native (`HermesWidgetProvider.kt`) and only reads what
/// we save here, so the app has to call [update] whenever the stats change.
class HomeWidgetService {
  HomeWidgetService._();
  static final HomeWidgetService instance = HomeWidgetService._();

  /// Must match the provider class declared in AndroidManifest.xml.
  static const _providerName = 'com.hermes.hermes_app.HermesWidgetProvider';

  Future<void> update(Stats stats) async {
    final goals = stats.goals;
    try {
      await HomeWidget.saveWidgetData<String>(
          'mascot_state', stats.mascotState.wire);
      await HomeWidget.saveWidgetData<int>(
          'screen_time_minutes', stats.screenTimeTodayMinutes);
      await HomeWidget.saveWidgetData<int>(
          'goals_done', goals.where((g) => g.doneToday).length);
      await HomeWidget.saveWidgetData<int>('goals_total', goals.length);
      await HomeWidget.updateWidget(qualifiedAndroidName: _providerName);
    } catch (e) {
      // No widget on tests, iOS or desktop: never let it break the app.
      debugPrint('Could not update the home screen widget: $e');
    }
  }
}
