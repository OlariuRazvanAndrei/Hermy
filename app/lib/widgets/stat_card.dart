import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Visual hierarchy level for [StatCard].
enum StatCardEmphasis {
  /// Featured primary metric (e.g. "Timp recâștigat" hero on Home).
  hero,

  /// Highlighted compact metric using the primary teal action color (e.g. "Timp recâștigat" on Screen time).
  positive,

  /// Distinct secondary metric using lavender (e.g. "Timp investit în tine", separate from reclaimed).
  accent,

  /// Supporting metric (e.g. "Screen time azi").
  standard,
}

/// One number with a label. Used for the metrics on the home and screen-time
/// screens. Reclaimed and invested time are always displayed separately and
/// never summed (see AGENTS.md).
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.icon,
    this.badge,
    this.emphasis = StatCardEmphasis.standard,
  });

  final String label;
  final String value;
  final String? hint;
  final IconData? icon;
  final String? badge;
  final StatCardEmphasis emphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isHero = emphasis == StatCardEmphasis.hero;

    final Color? surfaceColor = switch (emphasis) {
      StatCardEmphasis.hero => Color.alphaBlend(
          tokens.action.withValues(alpha: isDark ? 0.18 : 0.09),
          theme.cardTheme.color ?? tokens.sheet,
        ),
      StatCardEmphasis.positive => Color.alphaBlend(
          tokens.action.withValues(alpha: isDark ? 0.12 : 0.06),
          theme.cardTheme.color ?? tokens.sheet,
        ),
      StatCardEmphasis.accent || StatCardEmphasis.standard => null,
    };

    final Color borderColor = switch (emphasis) {
      StatCardEmphasis.hero => tokens.action.withValues(alpha: isDark ? 0.42 : 0.3),
      StatCardEmphasis.positive => tokens.action.withValues(alpha: isDark ? 0.34 : 0.25),
      StatCardEmphasis.accent => tokens.accent.withValues(alpha: isDark ? 0.45 : 0.65),
      StatCardEmphasis.standard => tokens.outline.withValues(alpha: 0.75),
    };

    final Color iconBg = switch (emphasis) {
      StatCardEmphasis.hero => tokens.action,
      StatCardEmphasis.positive => tokens.action.withValues(alpha: isDark ? 0.24 : 0.15),
      StatCardEmphasis.accent => tokens.accent.withValues(alpha: isDark ? 0.25 : 0.35),
      StatCardEmphasis.standard => tokens.outline.withValues(alpha: isDark ? 0.45 : 0.55),
    };

    final Color iconFg = switch (emphasis) {
      StatCardEmphasis.hero => tokens.onAction,
      StatCardEmphasis.positive => tokens.action,
      StatCardEmphasis.accent => tokens.ink,
      StatCardEmphasis.standard => tokens.ink,
    };

    final Color valueColor =
        (isHero || emphasis == StatCardEmphasis.positive) ? tokens.action : tokens.ink;

    return Card(
      margin: EdgeInsets.zero,
      color: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.card),
        side: BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: EdgeInsets.all(isHero ? HermesSpace.m : HermesSpace.s + 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: isHero ? 32 : 26,
                    height: isHero ? 32 : 26,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(isHero ? 10 : 8),
                    ),
                    child: Icon(icon, size: isHero ? 17 : 15, color: iconFg),
                  ),
                  const SizedBox(width: HermesSpace.s),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isHero ? tokens.ink : tokens.mutedInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: HermesSpace.s,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.sheet.withValues(alpha: isDark ? 0.7 : 0.85),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: tokens.outline.withValues(alpha: 0.75),
                      ),
                    ),
                    child: Text(
                      badge!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.mutedInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: isHero ? HermesSpace.s + 2 : HermesSpace.s),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: headline(size: isHero ? 34 : 24).copyWith(color: valueColor),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    hint!,
                    style: theme.textTheme.bodySmall?.copyWith(color: tokens.mutedInk),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
