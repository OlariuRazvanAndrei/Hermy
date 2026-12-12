import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(HermesSpace.l),
      child: HermesContentWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: tokens.sand.withValues(alpha: isDark ? 0.20 : 0.55),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: PhosphorIcon(
                    PhosphorIconsDuotone.lockOpen,
                    size: 32,
                    color: tokens.accentStrong,
                    duotoneSecondaryOpacity: 0.25,
                  ),
                ),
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
                    icon: PhosphorIconsDuotone.checkCircle,
                    tint: tokens.successInk,
                    bg: tokens.success.withValues(alpha: isDark ? 0.22 : 0.20),
                    title: 'Ce citim',
                    subtitle: 'Ce aplicații folosești și câte minute pe zi.',
                  ),
                  const Divider(indent: 64),
                  _infoTile(
                    context,
                    icon: PhosphorIconsDuotone.prohibit,
                    tint: tokens.accentStrong,
                    bg: tokens.sand.withValues(alpha: isDark ? 0.20 : 0.48),
                    title: 'Ce NU citim',
                    subtitle: 'Mesajele tale și conținutul din aplicații.',
                  ),
                  const Divider(indent: 64),
                  _infoTile(
                    context,
                    icon: PhosphorIconsDuotone.cloudArrowUp,
                    tint: tokens.ink,
                    bg: tokens.action.withValues(alpha: isDark ? 0.16 : 0.10),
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
    required PhosphorDuotoneIconData icon,
    required Color tint,
    required Color bg,
    required String title,
    required String subtitle,
  }) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: HermesSpace.m,
        vertical: HermesSpace.xs + 2,
      ),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: PhosphorIcon(
            icon,
            size: 20,
            color: tint,
            duotoneSecondaryOpacity: 0.25,
          ),
        ),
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
