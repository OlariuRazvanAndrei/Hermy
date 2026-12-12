import 'package:material_ui/material_ui.dart';

import 'screens/chat_screen.dart';
import 'screens/goals_screen.dart';
import 'screens/home_screen.dart';
import 'screens/screen_time_screen.dart';
import 'services/notification_service.dart';
import 'services/nudge_background_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService.instance.init();
  NudgeBackgroundService.register();
  runApp(const HermesApp());
}

class HermesApp extends StatelessWidget {
  const HermesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hermes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D6F)),
        useMaterial3: true,
      ),
      home: const RootNavigation(),
    );
  }
}

/// Bottom navigation between the four screens. Each screen keeps its state
/// while the user switches tabs.
class RootNavigation extends StatefulWidget {
  const RootNavigation({super.key});

  @override
  State<RootNavigation> createState() => _RootNavigationState();
}

class _RootNavigationState extends State<RootNavigation> {
  int _index = 0;

  /// Goes up on every hidden "Check-in acum"; the Chat tab listens to it.
  final ValueNotifier<int> _checkinRequests = ValueNotifier(0);

  late final List<Widget> _screens = [
    HomeScreen(onCheckinNow: _checkinNow),
    const GoalsScreen(),
    ChatScreen(checkinRequests: _checkinRequests),
    const ScreenTimeScreen(),
  ];

  @override
  void dispose() {
    _checkinRequests.dispose();
    super.dispose();
  }

  /// Opens the Chat tab and starts the daily check-in.
  void _checkinNow() {
    setState(() => _index = 2);
    _checkinRequests.value++;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Acasă'),
          NavigationDestination(icon: Icon(Icons.flag_outlined), label: 'Goluri'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          NavigationDestination(
              icon: Icon(Icons.phone_android_outlined), label: 'Screen time'),
        ],
      ),
    );
  }
}
