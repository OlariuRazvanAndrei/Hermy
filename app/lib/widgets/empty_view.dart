import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme.dart';
import 'nature_decor.dart';

/// Consistent empty state in Hermes's voice: a calm organic illustration,
/// warm Romanian copy, and one clear next step when applicable.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final PhosphorDuotoneIconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Compact card variant for an empty section inside a populated screen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final textTheme = Theme.of(context).textTheme;

    if (compact) {
      return Card(
        margin: EdgeInsets.zero,
        color: tokens.secondarySurface,
        child: Padding(
          padding: const EdgeInsets.all(HermesSpace.m),
          child: Row(
            children: [
              NatureEmptyIllustration(icon: icon, compact: true),
              const SizedBox(width: HermesSpace.m - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        message!,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.mutedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(HermesSpace.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NatureEmptyIllustration(icon: icon),
              const SizedBox(height: HermesSpace.m + 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: headline(size: 24).copyWith(color: tokens.ink),
              ),
              if (message != null) ...[
                const SizedBox(height: HermesSpace.s),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                ),
              ],
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: HermesSpace.l),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const PhosphorIcon(
                    PhosphorIconsDuotone.plusCircle,
                    size: 18,
                    duotoneSecondaryOpacity: 0.25,
                  ),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
