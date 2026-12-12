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

/// The mascot's name, used in onboarding, chat and notifications. One place,
/// so the team (R4 owns the personality) can rename it in one line.
const String kMascotName = 'Hermi';

/// Supabase login, from `--dart-define=SUPABASE_URL=...` and
/// `--dart-define=SUPABASE_PUBLISHABLE_KEY=...` (the publishable or the legacy
/// anon key, never `service_role`). It is meant for apps, but it still stays
/// out of the code (rule 4). Empty = no login screen.
const String kSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String kSupabasePublishableKey =
    String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

/// Login is shown only when Supabase is configured and we are not in demo mode
/// (the demo starts straight on Acasă).
const bool kLoginEnabled =
    kSupabaseUrl != '' && kSupabasePublishableKey != '' && !kDemoMode;
