import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'config.dart';
import 'models/goal.dart';
import 'models/stats.dart';
import 'screens/chat_screen.dart';
import 'screens/goals_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/screen_time_screen.dart';
import 'services/api_service.dart';
import 'services/appearance_service.dart';
import 'services/auth_service.dart';
import 'services/daily_checkin_service.dart';
import 'services/home_widget_service.dart';
import 'services/notification_service.dart';
import 'services/nudge_background_service.dart';
import 'services/onboarding_service.dart';
import 'theme.dart';
import 'widgets/loading_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before runApp: the first screen depends on whether there is a session.
  await AuthService.instance.init();
  await AppearanceService.instance.load();
  NotificationService.instance.init();
  NudgeBackgroundService.register();
  runApp(const HermesApp());
}

class HermesApp extends StatelessWidget {
  const HermesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppearanceService.instance.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Hermes',
        debugShowCheckedModeBanner: false,
        theme: buildHermesTheme(),
        darkTheme: buildHermesTheme(brightness: Brightness.dark),
        themeMode: mode,
        home: const AppGate(),
      ),
    );
  }
}

/// Picks the first screen: login (if Supabase is configured and there is no
/// session) → onboarding (once) → the app. Demo mode goes straight to the app.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  /// Null while we read it from the phone.
  bool? _onboardingDone;

  /// A new user lands on Goluri after onboarding, to set the first goal (#7).
  bool _justOnboarded = false;

  @override
  void initState() {
    super.initState();
    AuthService.instance.sessionVersion.addListener(_refresh);
    if (kDemoMode) {
      _onboardingDone = true;
    } else {
      OnboardingService.instance.isDone().then((done) {
        if (mounted) setState(() => _onboardingDone = done);
      });
    }
  }

  @override
  void dispose() {
    AuthService.instance.sessionVersion.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  Future<void> _finishOnboarding() async {
    await OnboardingService.instance.markDone();
    if (!mounted) return;
    setState(() {
      _onboardingDone = true;
      _justOnboarded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    if (auth.isEnabled && !auth.isSignedIn) return const LoginScreen();
    final onboardingDone = _onboardingDone;
    if (onboardingDone == null) {
      return const Scaffold(body: LoadingView());
    }
    if (!onboardingDone) return OnboardingScreen(onDone: _finishOnboarding);
    return RootNavigation(initialIndex: _justOnboarded ? 1 : 0);
  }
}

/// Bottom navigation between the four screens. Each screen keeps its state
/// while the user switches tabs.
class RootNavigation extends StatefulWidget {
  const RootNavigation({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<RootNavigation> createState() => _RootNavigationState();
}

class _RootNavigationState extends State<RootNavigation> {
  late int _index = widget.initialIndex;

  /// Goes up on every "Check-in acum" (hidden long press or the daily
  /// notification); the Chat tab listens to it.
  final ValueNotifier<int> _checkinRequests = ValueNotifier(0);

  StreamSubscription<String?>? _notificationTaps;

  late final List<Widget> _screens = [
    HomeScreen(onCheckinNow: _checkinNow),
    const GoalsScreen(),
    ChatScreen(checkinRequests: _checkinRequests),
    const ScreenTimeScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _notificationTaps =
        NotificationService.instance.taps.listen(_openFromNotification);
    // The app may have been started by tapping the notification.
    NotificationService.instance.launchPayload().then(_openFromNotification);
    ApiService.instance.dataVersion.addListener(_rescheduleReminder);
    _rescheduleReminder();
  }

  @override
  void dispose() {
    _notificationTaps?.cancel();
    ApiService.instance.dataVersion.removeListener(_rescheduleReminder);
    _checkinRequests.dispose();
    super.dispose();
  }

  void _openFromNotification(String? payload) {
    if (!mounted || payload != DailyCheckinService.payload) return;
    _checkinNow();
  }

  /// Opens the Chat tab and starts the daily check-in.
  void _checkinNow() {
    setState(() => _index = 2);
    _checkinRequests.value++;
  }

  /// Once today's check-in is complete, today's reminder would only nag:
  /// schedule again after every change in the data.
  Future<void> _rescheduleReminder() async {
    try {
      final stats = await ApiService.instance.getStats();
      await HomeWidgetService.instance.update(stats);
      await DailyCheckinService.instance
          .reschedule(doneToday: _allActivitiesDone(stats));
    } catch (e) {
      debugPrint('Could not schedule the daily reminder: $e');
    }
  }

  static bool _allActivitiesDone(Stats stats) {
    final activities = stats.goals.where((g) => g.type == GoalType.activity);
    return activities.isNotEmpty && activities.every((g) => g.doneToday);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: tokens.outline.withValues(alpha: 0.6)),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: PhosphorIcon(
                PhosphorIconsDuotone.house,
                size: 24,
                duotoneSecondaryOpacity: 0.25,
              ),
              label: 'Acasă',
            ),
            NavigationDestination(
              icon: PhosphorIcon(
                PhosphorIconsDuotone.target,
                size: 24,
                duotoneSecondaryOpacity: 0.25,
              ),
              label: 'Goluri',
            ),
            NavigationDestination(
              icon: PhosphorIcon(
                PhosphorIconsDuotone.chatCircleDots,
                size: 24,
                duotoneSecondaryOpacity: 0.25,
              ),
              label: 'Chat',
            ),
            NavigationDestination(
              icon: PhosphorIcon(
                PhosphorIconsDuotone.hourglassMedium,
                size: 24,
                duotoneSecondaryOpacity: 0.25,
              ),
              label: 'Screen time',
            ),
          ],
        ),
      ),
    );
  }
}
