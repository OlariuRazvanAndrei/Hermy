import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme.dart';

/// Small, discreet label shown when the numbers on screen are simulated.
class DemoLabel extends StatelessWidget {
  const DemoLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpace.s + 4,
        vertical: HermesSpace.xs + 1,
      ),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.outline.withValues(alpha: 0.85)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PhosphorIcon(
            PhosphorIconsDuotone.flask,
            size: 14,
            color: tokens.accentStrong,
            duotoneSecondaryOpacity: 0.25,
          ),
          const SizedBox(width: HermesSpace.xs + 1),
          Text(
            'Date demo',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
