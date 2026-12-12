import 'package:flutter/foundation.dart';

/// Demo mode, switched on with `--dart-define=DEMO=true` (default: off).
///
/// In demo mode the app uses only the simulated data from `demo_data.dart` and
/// never syncs real screen time, so the demo numbers can't be overwritten.
const bool kDemoMode = bool.fromEnvironment('DEMO', defaultValue: false);

/// Backend base URL, from `--dart-define=API_URL=https://...` (default: empty).
/// Not a secret: the backend has no keys in its URL. Empty = in-memory mock.
const String kApiUrl = String.fromEnvironment('API_URL');

/// The real backend is used only when there is an API_URL and we are not in
/// demo mode: the demo numbers must stay the same whatever the backend holds.
bool useRealApi({required bool demo, required String apiUrl}) =>
    apiUrl.isNotEmpty && !demo;

/// True when [ApiService] talks to the backend at [kApiUrl].
final bool kUseRealApi = useRealApi(demo: kDemoMode, apiUrl: kApiUrl);

/// Hidden developer/demo tools (long press on the mascot = "Check-in acum").
/// Available in demo mode and in debug builds; invisible in a normal release.
const bool kHiddenToolsEnabled = kDemoMode || kDebugMode;
