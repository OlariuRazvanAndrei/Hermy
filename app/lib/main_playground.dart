import 'package:material_ui/material_ui.dart';

import 'screens/playground_screen.dart';
import 'services/appearance_service.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'theme.dart';

/// The Laborator: a separate entry point for testing the mascot, login,
/// onboarding, chat and notifications without Supabase or a backend.
///
///   flutter run -t lib/main_playground.dart
///
/// The real app (`lib/main.dart`) never imports this file, so none of it
/// ships in the normal APK.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AuthService.instance.useFakeAccounts();
  await AppearanceService.instance.load();
  NotificationService.instance.init();
  runApp(const PlaygroundApp());
}

class PlaygroundApp extends StatelessWidget {
  const PlaygroundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppearanceService.instance.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Hermes Laborator',
        debugShowCheckedModeBanner: false,
        theme: buildHermesTheme(),
        darkTheme: buildHermesTheme(brightness: Brightness.dark),
        themeMode: mode,
        home: const PlaygroundScreen(),
      ),
    );
  }
}
