import 'package:flutter/foundation.dart';

/// Demo mode, switched on with `--dart-define=DEMO=true` (default: off).
///
/// In demo mode the app uses only the simulated data from `demo_data.dart` and
/// never syncs real screen time, so the demo numbers can't be overwritten.
const bool kDemoMode = bool.fromEnvironment('DEMO', defaultValue: false);

/// Hidden developer/demo tools (long press on the mascot = "Check-in acum").
/// Available in demo mode and in debug builds; invisible in a normal release.
const bool kHiddenToolsEnabled = kDemoMode || kDebugMode;
