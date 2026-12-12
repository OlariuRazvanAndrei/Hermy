import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme.dart';

/// Organic nature header used at the top of non-habitat screens (Goluri,
/// Screen time) instead of a plain Material AppBar.
///
/// Draws a soft organic pebble blob and a subtle botanical leaf silhouette in
/// the top-right corner, keeping typography crisp and uncluttered.
class NaturePageHeader extends StatelessWidget {
  const NaturePageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _HeaderOrganicPainter(
                  blobColor: tokens.sand.withValues(alpha: isDark ? 0.10 : 0.42),
                  leafColor: tokens.accent.withValues(alpha: isDark ? 0.14 : 0.16),
                  veinColor: tokens.ink.withValues(alpha: isDark ? 0.16 : 0.12),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: HermesHeaderWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  HermesSpace.m + 4,
                  HermesSpace.m,
                  HermesSpace.m,
                  HermesSpace.m,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: headline(size: 30).copyWith(color: tokens.ink),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: HermesSpace.xs),
                            Text(
                              subtitle!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: tokens.mutedInk),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: HermesSpace.s),
                      trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aligns header content to the same max reading width as scrollable content.
class HermesHeaderWidth extends StatelessWidget {
  const HermesHeaderWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: child,
      ),
    );
  }
}

/// Subtle organic blob + botanical leaf watermark painted in the top-right
/// corner of hero cards (e.g. "Timp recâștigat").
class HeroLeafBackdrop extends StatelessWidget {
  const HeroLeafBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: CustomPaint(
        painter: _HeroOrganicPainter(
          blobColor: tokens.sand.withValues(alpha: isDark ? 0.12 : 0.36),
          leafColor: tokens.accent.withValues(alpha: isDark ? 0.16 : 0.16),
          veinColor: tokens.accentStrong.withValues(alpha: isDark ? 0.22 : 0.18),
        ),
      ),
    );
  }
}

/// Simple organic pebble + botanical sprig illustration for empty states.
class NatureEmptyIllustration extends StatelessWidget {
  const NatureEmptyIllustration({
    super.key,
    required this.icon,
    this.compact = false,
  });

  final PhosphorDuotoneIconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dimension = compact ? 52.0 : 96.0;

    return SizedBox.square(
      dimension: dimension,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _EmptyOrganicPainter(
                pebbleColor: tokens.sand.withValues(alpha: isDark ? 0.18 : 0.55),
                accentDotColor: tokens.accent.withValues(alpha: isDark ? 0.32 : 0.35),
                leafColor: tokens.success.withValues(alpha: isDark ? 0.45 : 0.52),
                compact: compact,
              ),
            ),
          ),
          PhosphorIcon(
            icon,
            size: compact ? 24 : 36,
            color: tokens.ink,
            duotoneSecondaryOpacity: 0.28,
          ),
        ],
      ),
    );
  }
}

class _HeaderOrganicPainter extends CustomPainter {
  const _HeaderOrganicPainter({
    required this.blobColor,
    required this.leafColor,
    required this.veinColor,
  });

  final Color blobColor;
  final Color leafColor;
  final Color veinColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft warm pebble behind the top-right corner of the header.
    final blobCenter = Offset(size.width * 0.90, size.height * 0.34);
    final blob = Path()
      ..moveTo(blobCenter.dx - 74, blobCenter.dy - 10)
      ..cubicTo(
        blobCenter.dx - 64,
        blobCenter.dy - 68,
        blobCenter.dx + 22,
        blobCenter.dy - 76,
        blobCenter.dx + 68,
        blobCenter.dy - 24,
      )
      ..cubicTo(
        blobCenter.dx + 96,
        blobCenter.dy + 12,
        blobCenter.dx + 64,
        blobCenter.dy + 68,
        blobCenter.dx + 4,
        blobCenter.dy + 62,
      )
      ..cubicTo(
        blobCenter.dx - 52,
        blobCenter.dy + 56,
        blobCenter.dx - 82,
        blobCenter.dy + 26,
        blobCenter.dx - 74,
        blobCenter.dy - 10,
      )
      ..close();
    canvas.drawPath(blob, Paint()..color = blobColor);

    // Subtle botanical leaf arching softly across the pebble.
    _drawLeaf(
      canvas,
      origin: Offset(size.width * 0.80, size.height * 0.88),
      length: 54,
      width: 24,
      angle: -math.pi * 0.34,
      fillColor: leafColor,
      veinColor: veinColor,
    );
  }

  @override
  bool shouldRepaint(_HeaderOrganicPainter old) =>
      old.blobColor != blobColor ||
      old.leafColor != leafColor ||
      old.veinColor != veinColor;
}

class _HeroOrganicPainter extends CustomPainter {
  const _HeroOrganicPainter({
    required this.blobColor,
    required this.leafColor,
    required this.veinColor,
  });

  final Color blobColor;
  final Color leafColor;
  final Color veinColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Organic pebble resting in the lower-right corner of the hero card.
    final cx = size.width * 0.88;
    final cy = size.height * 0.72;
    final blob = Path()
      ..moveTo(cx - 72, cy + 8)
      ..cubicTo(cx - 76, cy - 48, cx - 12, cy - 78, cx + 44, cy - 58)
      ..cubicTo(cx + 88, cy - 42, cx + 92, cy + 32, cx + 52, cy + 66)
      ..cubicTo(cx + 12, cy + 96, cx - 68, cy + 56, cx - 72, cy + 8)
      ..close();
    canvas.drawPath(blob, Paint()..color = blobColor);

    // Pair of quiet botanical leaves tucked into the corner.
    _drawLeaf(
      canvas,
      origin: Offset(size.width * 0.82, size.height * 0.92),
      length: 62,
      width: 28,
      angle: -math.pi * 0.36,
      fillColor: leafColor,
      veinColor: veinColor,
    );
    _drawLeaf(
      canvas,
      origin: Offset(size.width * 0.86, size.height * 0.94),
      length: 42,
      width: 20,
      angle: -math.pi * 0.62,
      fillColor: leafColor,
      veinColor: veinColor,
    );
  }

  @override
  bool shouldRepaint(_HeroOrganicPainter old) =>
      old.blobColor != blobColor ||
      old.leafColor != leafColor ||
      old.veinColor != veinColor;
}

class _EmptyOrganicPainter extends CustomPainter {
  const _EmptyOrganicPainter({
    required this.pebbleColor,
    required this.accentDotColor,
    required this.leafColor,
    required this.compact,
  });

  final Color pebbleColor;
  final Color accentDotColor;
  final Color leafColor;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    // Soft asymmetric organic pebble instead of a rigid circle.
    final pebble = Path()
      ..moveTo(c.dx - r, c.dy + r * 0.08)
      ..cubicTo(
        c.dx - r * 1.02,
        c.dy - r * 0.72,
        c.dx - r * 0.25,
        c.dy - r * 1.06,
        c.dx + r * 0.36,
        c.dy - r * 0.92,
      )
      ..cubicTo(
        c.dx + r * 0.98,
        c.dy - r * 0.78,
        c.dx + r * 1.08,
        c.dy + r * 0.14,
        c.dx + r * 0.74,
        c.dy + r * 0.76,
      )
      ..cubicTo(
        c.dx + r * 0.36,
        c.dy + r * 1.12,
        c.dx - r * 0.96,
        c.dy + r * 0.84,
        c.dx - r,
        c.dy + r * 0.08,
      )
      ..close();
    canvas.drawPath(pebble, Paint()..color = pebbleColor);

    if (!compact) {
      // Tiny decorative leaf and warm sun-speck around the full empty state.
      _drawLeaf(
        canvas,
        origin: Offset(size.width * 0.76, size.height * 0.28),
        length: 20,
        width: 10,
        angle: -math.pi * 0.22,
        fillColor: leafColor,
        veinColor: Colors.transparent,
      );
      canvas.drawCircle(
        Offset(size.width * 0.18, size.height * 0.24),
        4.5,
        Paint()..color = accentDotColor,
      );
      canvas.drawCircle(
        Offset(size.width * 0.84, size.height * 0.76),
        3.2,
        Paint()..color = accentDotColor,
      );
    }
  }

  @override
  bool shouldRepaint(_EmptyOrganicPainter old) =>
      old.pebbleColor != pebbleColor ||
      old.accentDotColor != accentDotColor ||
      old.leafColor != leafColor ||
      old.compact != compact;
}

void _drawLeaf(
  Canvas canvas, {
  required Offset origin,
  required double length,
  required double width,
  required double angle,
  required Color fillColor,
  required Color veinColor,
}) {
  canvas.save();
  canvas.translate(origin.dx, origin.dy);
  canvas.rotate(angle);

  final leaf = Path()
    ..moveTo(0, 0)
    ..cubicTo(length * 0.28, -width * 0.72, length * 0.72, -width * 0.62, length, 0)
    ..cubicTo(length * 0.72, width * 0.62, length * 0.28, width * 0.72, 0, 0)
    ..close();
  canvas.drawPath(leaf, Paint()..color = fillColor);

  if (veinColor.a > 0) {
    final vein = Path()
      ..moveTo(length * 0.08, 0)
      ..quadraticBezierTo(length * 0.48, -width * 0.06, length * 0.86, 0);
    canvas.drawPath(
      vein,
      Paint()
        ..color = veinColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }
  canvas.restore();
}
