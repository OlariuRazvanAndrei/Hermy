import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Consistent empty state in Hermes's voice: explains what is missing and
/// offers one clear next step when applicable.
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

  final IconData icon;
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
        child: Padding(
          padding: const EdgeInsets.all(HermesSpace.m),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: tokens.ink),
              ),
              const SizedBox(width: HermesSpace.s + HermesSpace.xs),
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
                      const SizedBox(height: 2),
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
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 30, color: tokens.action),
              ),
              const SizedBox(height: HermesSpace.m),
              Text(
                title,
                textAlign: TextAlign.center,
                style: headline(size: 22).copyWith(color: tokens.ink),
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
                  icon: const Icon(Icons.add, size: 18),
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
