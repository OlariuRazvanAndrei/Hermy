import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme.dart';
import 'nature_decor.dart';

/// Visual hierarchy level for [StatCard].
enum StatCardEmphasis {
  /// Featured primary metric ("Timp recâștigat" hero on Home: Caramel + leaf motif).
  hero,

  /// Highlighted compact Caramel metric ("Timp recâștigat" on Screen time).
  positive,

  /// Warm Nisip secondary card ("Timp investit în tine", kept separate from reclaimed).
  accent,

  /// Calm supporting metric ("Screen time azi", "Total azi").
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
  final PhosphorDuotoneIconData? icon;
  final String? badge;
  final StatCardEmphasis emphasis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isHero = emphasis == StatCardEmphasis.hero;

    final Color surfaceColor = switch (emphasis) {
      StatCardEmphasis.hero => Color.alphaBlend(
          tokens.accent.withValues(alpha: isDark ? 0.16 : 0.12),
          tokens.surface,
        ),
      StatCardEmphasis.positive => Color.alphaBlend(
          tokens.accent.withValues(alpha: isDark ? 0.14 : 0.10),
          tokens.surface,
        ),
      StatCardEmphasis.accent => tokens.secondarySurface,
      StatCardEmphasis.standard => tokens.surface,
    };

    final Color borderColor = switch (emphasis) {
      StatCardEmphasis.hero => tokens.accent.withValues(alpha: isDark ? 0.45 : 0.42),
      StatCardEmphasis.positive => tokens.accent.withValues(alpha: isDark ? 0.38 : 0.36),
      StatCardEmphasis.accent => tokens.sand.withValues(alpha: isDark ? 0.25 : 0.72),
      StatCardEmphasis.standard => tokens.outline.withValues(alpha: isDark ? 0.65 : 0.85),
    };

    final Color iconBg = switch (emphasis) {
      StatCardEmphasis.hero => tokens.accentStrong,
      StatCardEmphasis.positive =>
        tokens.accent.withValues(alpha: isDark ? 0.24 : 0.22),
      StatCardEmphasis.accent =>
        tokens.surface.withValues(alpha: isDark ? 0.42 : 0.78),
      StatCardEmphasis.standard =>
        tokens.sand.withValues(alpha: isDark ? 0.18 : 0.48),
    };

    final Color iconFg = switch (emphasis) {
      StatCardEmphasis.hero => tokens.onAccent,
      StatCardEmphasis.positive => tokens.accentStrong,
      StatCardEmphasis.accent => tokens.ink,
      StatCardEmphasis.standard => tokens.ink,
    };

    final Color valueColor = (isHero || emphasis == StatCardEmphasis.positive)
        ? tokens.accentStrong
        : tokens.ink;

    final radius = isHero ? HermesRadius.hero : HermesRadius.card;

    return Card(
      margin: EdgeInsets.zero,
      color: surfaceColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor),
      ),
      child: Stack(
        children: [
          if (isHero) const Positioned.fill(child: HeroLeafBackdrop()),
          Padding(
            padding: EdgeInsets.all(isHero ? HermesSpace.m : HermesSpace.m - 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[
                      Container(
                        width: isHero ? 34 : 28,
                        height: isHero ? 34 : 28,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(
                            isHero ? HermesRadius.badge : 10,
                          ),
                        ),
                        child: Center(
                          child: PhosphorIcon(
                            icon!,
                            size: isHero ? 19 : 16,
                            color: iconFg,
                            duotoneSecondaryOpacity: 0.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: HermesSpace.s + 2),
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
                          horizontal: HermesSpace.s + 2,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface.withValues(alpha: isDark ? 0.72 : 0.88),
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
                SizedBox(height: isHero ? HermesSpace.s + 4 : HermesSpace.s + 2),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: headline(size: isHero ? 34 : 24)
                          .copyWith(color: valueColor),
                    ),
                    if (hint != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        hint!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.mutedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
