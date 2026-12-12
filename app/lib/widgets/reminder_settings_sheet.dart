import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../config.dart';
import '../services/appearance_service.dart';
import '../services/auth_service.dart';
import '../services/daily_checkin_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';

/// Bottom sheet opened from the Chat tab: when the mascot comes by every
/// day, light or dark look, and the logout button.
class ReminderSettingsSheet extends StatefulWidget {
  const ReminderSettingsSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const ReminderSettingsSheet(),
      );

  @override
  State<ReminderSettingsSheet> createState() => _ReminderSettingsSheetState();
}

class _ReminderSettingsSheetState extends State<ReminderSettingsSheet> {
  ReminderSettings? _settings;

  @override
  void initState() {
    super.initState();
    DailyCheckinService.instance.loadSettings().then((settings) {
      if (mounted) setState(() => _settings = settings);
    });
  }

  Future<void> _save(ReminderSettings settings) async {
    setState(() => _settings = settings);
    if (settings.enabled) await NotificationService.instance.requestPermission();
    await DailyCheckinService.instance.saveSettings(settings);
  }

  Future<void> _pickTime(ReminderSettings settings) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: settings.hour, minute: settings.minute),
      helpText: 'Când să vin pe la tine?',
    );
    if (picked == null) return;
    await _save(settings.copyWith(hour: picked.hour, minute: picked.minute));
  }

  Future<void> _signOut() async {
    Navigator.of(context).pop();
    await AuthService.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final settings = _settings;
    if (settings == null) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final tokens = HermesTokens.of(context);
    final auth = AuthService.instance;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            secondary: PhosphorIcon(
              PhosphorIconsDuotone.bellRinging,
              size: 22,
              color: tokens.ink,
              duotoneSecondaryOpacity: 0.25,
            ),
            title: const Text('Notificare zilnică'),
            subtitle: Text('$kMascotName te cheamă la check-in'),
            value: settings.enabled,
            onChanged: (on) => _save(settings.copyWith(enabled: on)),
          ),
          ListTile(
            enabled: settings.enabled,
            leading: PhosphorIcon(
              PhosphorIconsDuotone.clock,
              size: 22,
              color: settings.enabled ? tokens.ink : tokens.mutedInk,
              duotoneSecondaryOpacity: 0.25,
            ),
            title: const Text('Ora'),
            trailing: Text(
              settings.timeLabel,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tokens.accentStrong,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            onTap: () => _pickTime(settings),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                HermesSpace.m, HermesSpace.s, HermesSpace.m, HermesSpace.s),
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
          // Demo: show the evening notification right now (debug/demo only).
          if (kHiddenToolsEnabled)
            ListTile(
              leading: PhosphorIcon(
                PhosphorIconsDuotone.flask,
                size: 22,
                color: tokens.accentStrong,
                duotoneSecondaryOpacity: 0.25,
              ),
              title: const Text('Trimite notificarea acum'),
              subtitle: const Text('Doar în demo / debug'),
              onTap: DailyCheckinService.instance.showNow,
            ),
          if (auth.isSignedIn)
            ListTile(
              leading: PhosphorIcon(
                PhosphorIconsDuotone.signOut,
                size: 22,
                color: tokens.danger,
                duotoneSecondaryOpacity: 0.25,
              ),
              title: const Text('Ieși din cont'),
              subtitle: auth.email == null ? null : Text(auth.email!),
              onTap: _signOut,
            ),
          const SizedBox(height: HermesSpace.s),
        ],
      ),
    );
  }
}
