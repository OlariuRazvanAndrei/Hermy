import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'hermes_motion.dart';

/// Explains the "Usage access" permission before sending the user to settings.
class UsageAccessView extends StatelessWidget {
  const UsageAccessView({
    super.key,
    required this.onOpenSettings,
    required this.onSkip,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(HermesSpace.l),
      child: HermesContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: tokens.action.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_open, size: 30, color: tokens.action),
              ),
            ),
            const SizedBox(height: HermesSpace.m),
            Text(
              'Ca să-ți dăm timpul înapoi, trebuie să știm unde se duce',
              style: headline(size: 24).copyWith(color: tokens.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: HermesSpace.l),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  _infoTile(
                    context,
                    icon: Icons.check,
                    tint: tokens.action,
                    title: 'Ce citim',
                    subtitle: 'Ce aplicații folosești și câte minute pe zi.',
                  ),
                  const Divider(indent: 64),
                  _infoTile(
                    context,
                    icon: Icons.block,
                    tint: tokens.accent,
                    title: 'Ce NU citim',
                    subtitle: 'Mesajele tale și conținutul din aplicații.',
                  ),
                  const Divider(indent: 64),
                  _infoTile(
                    context,
                    icon: Icons.cloud_upload_outlined,
                    tint: tokens.mutedInk,
                    title: 'Unde ajung datele',
                    subtitle: 'Pe serverul nostru, ca să-ți calculăm limitele și '
                        'timpul recâștigat.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: HermesSpace.m),
            Text(
              'În setări, caută aplicația în listă și activează accesul.',
              style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: HermesSpace.l),
            HermesPressable(
              child: FilledButton(
                onPressed: onOpenSettings,
                child: const Text('Deschide setările'),
              ),
            ),
            const SizedBox(height: HermesSpace.s),
            TextButton(onPressed: onSkip, child: const Text('Nu acum')),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(
    BuildContext context, {
    required IconData icon,
    required Color tint,
    required String title,
    required String subtitle,
  }) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: HermesSpace.m,
        vertical: HermesSpace.xs,
      ),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: tint),
      ),
      title: Text(
        title,
        style: textTheme.titleSmall?.copyWith(
          color: tokens.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
      ),
    );
  }
}
