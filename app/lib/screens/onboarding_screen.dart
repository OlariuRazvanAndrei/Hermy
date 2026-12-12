import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../models/mascot_state.dart';
import '../services/daily_checkin_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';
import '../widgets/habitat_scaffold.dart';

/// Three short pages where the mascot introduces itself, lets the user try
/// how it reacts to screen time, and asks when to come by every day.
/// Shown once, after the first login (or the first start without login).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

/// The three days the user can try on page two.
const _sampleDays = <(MascotState, String)>[
  (MascotState.sad, '5h de scroll'),
  (MascotState.neutral, 'o zi normală'),
  (MascotState.excited, 'goluri bifate'),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  MascotState _sample = MascotState.sad;
  ReminderSettings _reminder = const ReminderSettings();
  bool _finishing = false;

  static const _pageCount = 3;

  @override
  void initState() {
    super.initState();
    DailyCheckinService.instance.loadSettings().then((settings) {
      if (mounted) setState(() => _reminder = settings);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// One habitat for all pages: its weather follows the page.
  MascotState get _habitatState {
    switch (_page) {
      case 0:
        return MascotState.excited;
      case 1:
        return _sample;
      default:
        return MascotState.happy;
    }
  }

  void _next() {
    if (_page < _pageCount - 1) {
      final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        _pages.jumpToPage(_page + 1);
      } else {
        _pages.nextPage(
          duration: HermesMotion.page,
          curve: HermesMotion.easeOut,
        );
      }
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    // Asked here, right after the mascot explained why, not on first launch.
    if (_reminder.enabled) await NotificationService.instance.requestPermission();
    await DailyCheckinService.instance.saveSettings(_reminder);
    widget.onDone();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminder.hour, minute: _reminder.minute),
      helpText: 'Când să vin pe la tine?',
    );
    if (picked == null) return;
    setState(() {
      _reminder = _reminder.copyWith(hour: picked.hour, minute: picked.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _pageCount - 1;
    final brightness = Theme.of(context).brightness;
    return Scaffold(
      body: HabitatScaffold(
        state: _habitatState,
        skyFraction: 0.42,
        overlay: last
            ? null
            : TextButton(
                onPressed: _finish,
                style: TextButton.styleFrom(
                  foregroundColor: onSkyFor(_habitatState, brightness: brightness),
                ),
                child: const Text('Sari peste'),
              ),
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [_hello(), _moods(), _reminderPage()],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    HermesSpace.l, 0, HermesSpace.l, HermesSpace.m),
                child: Row(
                  children: [
                    _dots(),
                    const Spacer(),
                    FilledButton(
                      onPressed: _finishing ? null : _next,
                      child: Text(last ? 'Hai să începem!' : 'Mai departe'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _text(String title, String body, [Widget? extra]) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          HermesSpace.l, HermesSpace.xl, HermesSpace.l, HermesSpace.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: headline()),
          const SizedBox(height: HermesSpace.s + HermesSpace.xs),
          Text(body, style: mascotVoice(size: 17)),
          if (extra != null) ...[const SizedBox(height: HermesSpace.l), extra],
        ],
      ),
    );
  }

  Widget _hello() => _text(
        'Salut! Eu sunt $kMascotName.',
        'Celelalte aplicații vor timpul tău. Eu vreau să ți-l dau înapoi. '
            'Apasă pe mine dacă nu mă crezi.',
      );

  Widget _moods() => _text(
        'Simt cât stai pe telefon',
        'Mult ecran mă obosește, timpul petrecut departe de el îmi dă energie. '
            'Alege o zi și uită-te la mine.',
        Wrap(
          spacing: HermesSpace.s,
          runSpacing: HermesSpace.s,
          children: [
            for (final (state, caption) in _sampleDays)
              ChoiceChip(
                label: Text(caption),
                selected: _sample == state,
                onSelected: (_) => setState(() => _sample = state),
              ),
          ],
        ),
      );

  Widget _reminderPage() {
    final tokens = HermesTokens.of(context);
    final muted = !_reminder.enabled;
    return _text(
      'Vin pe la tine o dată pe zi',
      'Te întreb cum a fost ziua. Durează sub un minut, '
          'apoi te trimit înapoi la viața reală.',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The time itself is the control: tap it to change it.
          InkWell(
            onTap: muted ? null : _pickTime,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: HermesSpace.xs),
              child: Text(
                _reminder.timeLabel,
                semanticsLabel:
                    'Ora notificării: ${_reminder.timeLabel}. Atinge ca s-o schimbi.',
                style: headline(size: 64).copyWith(
                  color: muted
                      ? tokens.mutedInk.withValues(alpha: 0.5)
                      : tokens.accentStrong,
                  decoration: TextDecoration.underline,
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationColor: tokens.accentStrong.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Trimite-mi notificarea zilnică'),
            value: _reminder.enabled,
            onChanged: (on) =>
                setState(() => _reminder = _reminder.copyWith(enabled: on)),
          ),
        ],
      ),
    );
  }

  Widget _dots() {
    final tokens = HermesTokens.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: 'Pagina ${_page + 1} din $_pageCount',
      child: Row(
        children: [
          for (var i = 0; i < _pageCount; i++)
            AnimatedContainer(
              duration: reduceMotion ? Duration.zero : HermesMotion.quick,
              curve: HermesMotion.easeOut,
              margin: const EdgeInsets.only(right: 6),
              width: i == _page ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == _page ? tokens.accentStrong : tokens.sand,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
