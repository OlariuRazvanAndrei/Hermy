import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../models/goal.dart';
import '../services/scroll_timer_service.dart';
import '../theme.dart';

/// On/off switch for the floating anti-scroll timer (Screen time tab).
///
/// Turning it on may first send the user to Settings > Display over other
/// apps; when they come back with the permission, the timer starts by itself.
class ScrollTimerCard extends StatefulWidget {
  const ScrollTimerCard({super.key, required this.goals});

  /// Used to also watch the apps of the `screen_limit` goals.
  final List<Goal> goals;

  @override
  State<ScrollTimerCard> createState() => _ScrollTimerCardState();
}

class _ScrollTimerCardState extends State<ScrollTimerCard> {
  late final AppLifecycleListener _lifecycle;
  bool _enabled = false;

  /// True while we wait for the user to grant the overlay permission.
  bool _waitingForPermission = false;

  ScrollTimerService get _service => ScrollTimerService.instance;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _service.isEnabled().then((enabled) {
      if (mounted) setState(() => _enabled = enabled);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _onResume() async {
    if (!_waitingForPermission) return;
    _waitingForPermission = false;
    final started = await _service.start(ScrollTimerService.watchedApps(widget.goals));
    if (!mounted) return;
    setState(() => _enabled = started);
    if (!started) {
      _showMessage('Fără permisiunea „Afișare peste alte aplicații”, '
          'cronometrul nu poate apărea.');
    }
  }

  Future<void> _toggle(bool turnOn) async {
    if (!turnOn) {
      setState(() => _enabled = false);
      await _service.stop();
      return;
    }
    final started = await _service.start(ScrollTimerService.watchedApps(widget.goals));
    if (!mounted) return;
    if (started) {
      setState(() => _enabled = true);
      _showMessage('Gata. Deschide Instagram sau YouTube și uită-te în colț.');
      return;
    }
    _waitingForPermission = true;
    _showMessage('Permite „Afișare peste alte aplicații” pentru Hermes, '
        'apoi revino aici.');
    try {
      await _service.openOverlaySettings();
    } catch (e) {
      _waitingForPermission = false;
      _showMessage('Nu am putut deschide setările. Caută „Afișare peste alte '
          'aplicații” în setările telefonului.');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(HermesSpace.m + 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PhosphorIcon(
              PhosphorIconsDuotone.timer,
              color: tokens.accentStrong,
              size: 26,
              duotoneSecondaryOpacity: 0.25,
            ),
            const SizedBox(width: HermesSpace.m - 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cronometru peste aplicații',
                    style: textTheme.titleMedium?.copyWith(color: tokens.ink),
                  ),
                  const SizedBox(height: HermesSpace.xs),
                  Text(
                    'Când deschizi Instagram, YouTube sau TikTok, un ceas mic '
                    'și semi-transparent numără în colț cât stai acolo. '
                    'Îl muți trăgându-l cu degetul.',
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.mutedInk,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: HermesSpace.s),
            Switch(
              value: _enabled,
              onChanged: _toggle,
            ),
          ],
        ),
      ),
    );
  }
}
