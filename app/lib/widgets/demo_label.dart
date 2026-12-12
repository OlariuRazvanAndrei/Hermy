import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Small, discreet label shown when the numbers on screen are simulated.
class DemoLabel extends StatelessWidget {
  const DemoLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: HermesSpace.s + 2,
        vertical: HermesSpace.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.sheet.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.outline.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.science_outlined, size: 13, color: tokens.mutedInk),
          const SizedBox(width: HermesSpace.xs),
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
