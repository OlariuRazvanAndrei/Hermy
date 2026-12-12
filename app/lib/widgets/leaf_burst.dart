import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Launches a brief celebratory rain of botanical leaves in the nearest
/// [Overlay] above the screen, originating from [originKey]'s center.
///
/// Uses a single [AnimationController] (~800 ms, ease-out burst + simple
/// gravity) painting inside a [RepaintBoundary] and [IgnorePointer], with zero
/// `setState` calls on the underlying screen. Returns the created [OverlayEntry]
/// so callers can cancel it cleanly if the triggering widget disposes early, or
/// `null` when reduced motion is active or no [Overlay] is mounted.
OverlayEntry? showLeafBurstOverlay({
  required BuildContext context,
  required GlobalKey originKey,
  VoidCallback? onRemoved,
}) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  if (reduceMotion) return null;

  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return null;

  final originBox = originKey.currentContext?.findRenderObject() as RenderBox?;
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  if (originBox == null || !originBox.attached || overlayBox == null || !overlayBox.attached) {
    return null;
  }

  final globalCenter = originBox.localToGlobal(
    originBox.size.center(Offset.zero),
  );
  final localOrigin = overlayBox.globalToLocal(globalCenter);
  final tokens = HermesTokens.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => LeafBurstOverlay(
      origin: localOrigin,
      tokens: tokens,
      isDark: isDark,
      onComplete: () {
        if (entry.mounted) {
          entry.remove();
        }
        onRemoved?.call();
      },
    ),
  );

  overlay.insert(entry);
  return entry;
}

/// Overlay layer that animates [leafCount] botanical leaves bursting from
/// [origin], gently tumbling and falling with gravity (~800 ms).
class LeafBurstOverlay extends StatefulWidget {
  const LeafBurstOverlay({
    super.key,
    required this.origin,
    required this.tokens,
    required this.isDark,
    required this.onComplete,
  });

  /// Number of leaves emitted per check-in (between 8 and 12).
  static const int leafCount = 10;

  final Offset origin;
  final HermesTokens tokens;
  final bool isDark;
  final VoidCallback onComplete;

  @override
  State<LeafBurstOverlay> createState() => LeafBurstOverlayState();
}

@visibleForTesting
class LeafBurstOverlayState extends State<LeafBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: HermesMotion.leafBurst,
  );

  @visibleForTesting
  bool get isAnimating => _controller.isAnimating;

  @visibleForTesting
  double get progress => _controller.value;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_handleStatus);
    _controller.forward();
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _LeafBurstPainter(
              origin: widget.origin,
              animation: _controller,
              tokens: widget.tokens,
              isDark: widget.isDark,
            ),
          ),
        ),
      ),
    );
  }
}

enum _LeafTone { sage, sand, caramel, caramelStrong }

class _LeafParticle {
  const _LeafParticle({
    required this.burstDx,
    required this.burstDy,
    required this.gravity,
    required this.swayAmplitude,
    required this.swayPhase,
    required this.initialAngle,
    required this.spin,
    required this.length,
    required this.width,
    required this.delay,
    required this.tone,
  });

  final double burstDx;
  final double burstDy;
  final double gravity;
  final double swayAmplitude;
  final double swayPhase;
  final double initialAngle;
  final double spin;
  final double length;
  final double width;
  final double delay;
  final _LeafTone tone;
}

class _LeafBurstPainter extends CustomPainter {
  _LeafBurstPainter({
    required this.origin,
    required this.animation,
    required this.tokens,
    required this.isDark,
  }) : super(repaint: animation);

  final Offset origin;
  final Animation<double> animation;
  final HermesTokens tokens;
  final bool isDark;

  /// Pre-built unit botanical leaf centered at `(0, 0)` spanning `[-0.5, 0.5]`
  /// along X and `[-0.5, 0.5]` along Y so painting allocates zero [Path] objects.
  static final Path _unitLeafPath = Path()
    ..moveTo(-0.5, 0)
    ..cubicTo(-0.22, -0.78, 0.26, -0.62, 0.5, 0)
    ..cubicTo(0.26, 0.62, -0.22, 0.78, -0.5, 0)
    ..close();

  /// Ten hand-tuned botanical leaves fanning upward and outward from the tick
  /// circle before drifting gently downward with simple gravity.
  static const List<_LeafParticle> _particles = [
    _LeafParticle(
      burstDx: -62,
      burstDy: -46,
      gravity: 98,
      swayAmplitude: 5.5,
      swayPhase: 0.4,
      initialAngle: -2.4,
      spin: -1.7,
      length: 12.5,
      width: 6.8,
      delay: 0.00,
      tone: _LeafTone.sage,
    ),
    _LeafParticle(
      burstDx: -42,
      burstDy: -74,
      gravity: 118,
      swayAmplitude: 4.5,
      swayPhase: 1.3,
      initialAngle: -1.9,
      spin: 1.9,
      length: 13.5,
      width: 7.2,
      delay: 0.02,
      tone: _LeafTone.caramel,
    ),
    _LeafParticle(
      burstDx: -22,
      burstDy: -86,
      gravity: 126,
      swayAmplitude: 6.0,
      swayPhase: 2.2,
      initialAngle: -1.5,
      spin: -1.5,
      length: 11.0,
      width: 6.0,
      delay: 0.04,
      tone: _LeafTone.sand,
    ),
    _LeafParticle(
      burstDx: -6,
      burstDy: -64,
      gravity: 108,
      swayAmplitude: 4.0,
      swayPhase: 0.9,
      initialAngle: -1.1,
      spin: 1.4,
      length: 10.0,
      width: 5.4,
      delay: 0.06,
      tone: _LeafTone.sage,
    ),
    _LeafParticle(
      burstDx: 16,
      burstDy: -82,
      gravity: 124,
      swayAmplitude: 5.2,
      swayPhase: 3.1,
      initialAngle: -0.9,
      spin: 1.8,
      length: 14.0,
      width: 7.4,
      delay: 0.01,
      tone: _LeafTone.caramelStrong,
    ),
    _LeafParticle(
      burstDx: 38,
      burstDy: -70,
      gravity: 114,
      swayAmplitude: 6.5,
      swayPhase: 1.8,
      initialAngle: -0.6,
      spin: -2.0,
      length: 12.0,
      width: 6.5,
      delay: 0.03,
      tone: _LeafTone.sage,
    ),
    _LeafParticle(
      burstDx: 58,
      burstDy: -50,
      gravity: 102,
      swayAmplitude: 5.0,
      swayPhase: 2.7,
      initialAngle: -0.35,
      spin: 1.6,
      length: 13.0,
      width: 7.0,
      delay: 0.05,
      tone: _LeafTone.sand,
    ),
    _LeafParticle(
      burstDx: 72,
      burstDy: -28,
      gravity: 88,
      swayAmplitude: 4.2,
      swayPhase: 0.2,
      initialAngle: 0.15,
      spin: -1.5,
      length: 10.5,
      width: 5.6,
      delay: 0.07,
      tone: _LeafTone.caramel,
    ),
    _LeafParticle(
      burstDx: -52,
      burstDy: -24,
      gravity: 84,
      swayAmplitude: 4.8,
      swayPhase: 3.9,
      initialAngle: -2.8,
      spin: 1.5,
      length: 10.5,
      width: 5.8,
      delay: 0.06,
      tone: _LeafTone.sand,
    ),
    _LeafParticle(
      burstDx: 28,
      burstDy: -48,
      gravity: 96,
      swayAmplitude: 5.8,
      swayPhase: 4.5,
      initialAngle: -0.75,
      spin: -1.6,
      length: 11.5,
      width: 6.2,
      delay: 0.08,
      tone: _LeafTone.sage,
    ),
  ];

  Color _colorFor(_LeafTone tone) => switch (tone) {
        _LeafTone.sage => tokens.success,
        _LeafTone.sand => isDark
            ? tokens.sand
            : Color.lerp(tokens.sand, tokens.accent, 0.28)!,
        _LeafTone.caramel => tokens.accent,
        _LeafTone.caramelStrong => isDark ? tokens.accent : tokens.accentStrong,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final globalT = animation.value;
    if (globalT <= 0.0 || globalT >= 1.0) return;

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final veinPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round;

    final baseVeinColor = isDark ? tokens.background : tokens.onSuccess;

    for (final leaf in _particles) {
      final span = 1.0 - leaf.delay;
      final t = ((globalT - leaf.delay) / span).clamp(0.0, 1.0);
      if (t <= 0.0 || t >= 1.0) continue;

      final burstT = HermesMotion.easeOut.transform(t);
      final flutter = math.sin(t * math.pi * 2.4 + leaf.swayPhase) *
          leaf.swayAmplitude *
          t;
      final x = origin.dx + leaf.burstDx * burstT + flutter;
      final y = origin.dy + leaf.burstDy * burstT + leaf.gravity * t * t;

      // Never start from scale(0): bloom quickly from 0.55 -> 1.0, then hold.
      final scale = t < 0.16
          ? 0.55 + 0.45 * HermesMotion.easeOut.transform(t / 0.16)
          : 1.0 - 0.12 * ((t - 0.65) / 0.35).clamp(0.0, 1.0);

      // Crisp entrance, gentle fade-out during the final third of the fall.
      final fadeIn = (t / 0.08).clamp(0.0, 1.0);
      final fadeOut = t < 0.62
          ? 1.0
          : 1.0 - HermesMotion.easeOut.transform((t - 0.62) / 0.38);
      final opacity = (fadeIn * fadeOut).clamp(0.0, 1.0);
      if (opacity <= 0.01) continue;

      final angle = leaf.initialAngle + leaf.spin * t;
      final len = leaf.length * scale;
      final wid = leaf.width * scale;

      fillPaint.color = _colorFor(leaf.tone).withValues(alpha: opacity);
      veinPaint.color = baseVeinColor.withValues(alpha: opacity * 0.34);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);

      canvas.save();
      canvas.scale(len, wid);
      canvas.drawPath(_unitLeafPath, fillPaint);
      canvas.restore();

      canvas.drawLine(
        Offset(-len * 0.34, 0),
        Offset(len * 0.34, 0),
        veinPaint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LeafBurstPainter old) =>
      old.origin != origin ||
      old.animation != animation ||
      old.tokens != tokens ||
      old.isDark != isDark;
}
