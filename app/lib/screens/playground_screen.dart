import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../main.dart' show AppGate;
import '../models/mascot_state.dart';
import '../services/appearance_service.dart';
import '../services/auth_service.dart';
import '../services/daily_checkin_service.dart';
import '../services/notification_service.dart';
import '../services/onboarding_service.dart';
import '../theme.dart';
import '../widgets/mascot_habitat.dart';
import '../widgets/mascot_view.dart';
import 'chat_screen.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// The "Laborator": a test bench for R2's parts, started with
/// `flutter run -t lib/main_playground.dart`. Not part of the real app.
///
/// - every mascot state and expression, live, in light and dark;
/// - login with fake accounts (no Supabase), including the error cases;
/// - onboarding, chat and the daily notification, one tap each.
class PlaygroundScreen extends StatefulWidget {
  const PlaygroundScreen({super.key});

  @override
  State<PlaygroundScreen> createState() => _PlaygroundScreenState();
}

class _PlaygroundScreenState extends State<PlaygroundScreen> {
  MascotState _state = MascotState.happy;
  MascotExpression _expression = MascotExpression.normal;
  bool _animated = true;
  int _taps = 0;
  StreamSubscription<String?>? _notificationTaps;

  @override
  void initState() {
    super.initState();
    AuthService.instance.sessionVersion.addListener(_refresh);
    // Same flow as the real app: tapping the reminder starts the check-in.
    _notificationTaps =
        NotificationService.instance.taps.listen(_openFromNotification);
    NotificationService.instance.launchPayload().then(_openFromNotification);
  }

  @override
  void dispose() {
    _notificationTaps?.cancel();
    AuthService.instance.sessionVersion.removeListener(_refresh);
    super.dispose();
  }

  void _openFromNotification(String? payload) {
    if (!mounted || payload != DailyCheckinService.payload) return;
    final requests = ValueNotifier(0);
    _open(ChatScreen(checkinRequests: requests));
    // After the chat is built and listening.
    WidgetsBinding.instance.addPostFrameCallback((_) => requests.value++);
  }

  void _refresh() => setState(() {});

  void _say(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Laborator')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: HermesSpace.xl),
        children: [
          MascotHabitat(
            state: _state,
            expression: _expression,
            height: 260,
            mascotSize: 140,
            onMascotTap: () => setState(() => _taps++),
          ),
          _section('Mascota', 'Atinge mascota: reacționează. Atingeri: $_taps'),
          _chips<MascotState>(
            MascotState.values,
            _state,
            (state) => state.label,
            (state) => setState(() => _state = state),
          ),
          const SizedBox(height: HermesSpace.s),
          _chips<MascotExpression>(
            MascotExpression.values,
            _expression,
            _expressionLabel,
            (expression) => setState(() => _expression = expression),
          ),
          SwitchListTile(
            title: const Text('Animată'),
            subtitle: const Text('Oprit = copia statică din chat'),
            value: _animated,
            onChanged: (on) => setState(() => _animated = on),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: HermesSpace.m),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: HermesSpace.m,
              children: [
                for (final state in MascotState.values)
                  Column(
                    children: [
                      MascotView(state: state, size: 56, animated: _animated),
                      Text(state.label, style: TextStyle(color: tokens.mutedInk)),
                    ],
                  ),
              ],
            ),
          ),
          _section('Temă', 'Aceleași ecrane, ziua și noaptea.'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: HermesSpace.m),
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: AppearanceService.instance.mode,
              builder: (context, mode, _) => SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('Ca telefonul')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Zi')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Noapte')),
                ],
                selected: {mode},
                onSelectionChanged: (value) =>
                    AppearanceService.instance.setMode(value.first),
              ),
            ),
          ),
          _section(
            'Login (conturi de test)',
            'Fără Supabase. Cont existent: ${FakeAccounts.demoEmail} / '
                '${FakeAccounts.demoPassword}. Email care începe cu „offline” = '
                'fără internet. Cont nou cu „confirm” în email = cere confirmare.',
          ),
          ListTile(
            leading: Icon(
              AuthService.instance.isSignedIn ? Icons.verified_user : Icons.person_off,
              color: tokens.action,
            ),
            title: Text(AuthService.instance.isSignedIn
                ? 'Conectat: ${AuthService.instance.email}'
                : 'Neconectat'),
            trailing: AuthService.instance.isSignedIn
                ? TextButton(
                    onPressed: AuthService.instance.signOut,
                    child: const Text('Ieși'),
                  )
                : null,
          ),
          _action(Icons.login, 'Deschide ecranul de login', () async {
            await _open(const _LoginUntilSignedIn());
            if (AuthService.instance.isSignedIn) {
              _say('Login reușit: ${AuthService.instance.email}');
            }
          }),
          _section('Onboarding și chat', null),
          _action(Icons.waving_hand_outlined, 'Deschide onboarding-ul', () {
            _open(Builder(
              builder: (context) =>
                  OnboardingScreen(onDone: () => Navigator.of(context).pop()),
            ));
          }),
          _action(Icons.restart_alt, 'Resetează onboarding-ul', () async {
            await OnboardingService.instance.reset();
            _say('La următoarea pornire a aplicației apare din nou.');
          }),
          _action(Icons.chat_bubble_outline, 'Deschide chat-ul (date simulate)', () {
            _open(const ChatScreen());
          }),
          _action(Icons.play_circle_outline, 'Aplicația completă (login → onboarding → tab-uri)',
              () {
            _open(const AppGate());
          }),
          _section('Notificarea zilnică', 'Atinge notificarea: se deschide chat-ul.'),
          _action(Icons.notifications_active_outlined, 'Trimite-o acum', () async {
            await DailyCheckinService.instance.showNow();
            _say('Trimisă. Uită-te în bara de notificări.');
          }),
          _action(Icons.schedule, 'Programeaz-o peste 1 minut (închide aplicația)', () async {
            final at = await DailyCheckinService.instance
                .scheduleTestIn(const Duration(minutes: 1));
            _say('Programată la ${at.hour.toString().padLeft(2, '0')}:'
                '${at.minute.toString().padLeft(2, '0')}. Poate întârzia puțin.');
          }),
        ],
      ),
    );
  }

  Widget _section(String title, String? hint) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          HermesSpace.m, HermesSpace.l, HermesSpace.m, HermesSpace.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: headline(size: 22)),
          if (hint != null) ...[
            const SizedBox(height: HermesSpace.xs),
            Text(hint, style: TextStyle(color: HermesTokens.of(context).mutedInk)),
          ],
        ],
      ),
    );
  }

  Widget _chips<T>(
    List<T> values,
    T selected,
    String Function(T) label,
    ValueChanged<T> onSelected,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HermesSpace.m),
      child: Wrap(
        spacing: HermesSpace.s,
        runSpacing: HermesSpace.s,
        children: [
          for (final value in values)
            ChoiceChip(
              label: Text(label(value)),
              selected: value == selected,
              onSelected: (_) => onSelected(value),
            ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String title, VoidCallback onTap) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );

  static String _expressionLabel(MascotExpression expression) {
    switch (expression) {
      case MascotExpression.normal:
        return 'normală';
      case MascotExpression.poked:
        return 'atinsă';
      case MascotExpression.thinking:
        return 'se gândește';
      case MascotExpression.listening:
        return 'ascultă';
      case MascotExpression.shy:
        return 'nu se uită';
      case MascotExpression.talking:
        return 'vorbește';
    }
  }
}

/// The login screen doesn't navigate by itself (in the app, [AppGate] does):
/// here we close it as soon as the fake login succeeds.
class _LoginUntilSignedIn extends StatefulWidget {
  const _LoginUntilSignedIn();

  @override
  State<_LoginUntilSignedIn> createState() => _LoginUntilSignedInState();
}

class _LoginUntilSignedInState extends State<_LoginUntilSignedIn> {
  @override
  void initState() {
    super.initState();
    AuthService.instance.sessionVersion.addListener(_closeWhenSignedIn);
  }

  @override
  void dispose() {
    AuthService.instance.sessionVersion.removeListener(_closeWhenSignedIn);
    super.dispose();
  }

  void _closeWhenSignedIn() {
    if (AuthService.instance.isSignedIn && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => const LoginScreen();
}
