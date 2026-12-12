import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'hermes_motion.dart';

/// Non-interactive custom goal tick circle used on HomeScreen rows.
///
/// Replaces generic Material check/radio icons with an organic circle that
/// fills with Salvie (`tokens.success`) when completed.
class GoalTickBadge extends StatelessWidget {
  const GoalTickBadge({
    super.key,
    required this.done,
    this.exceeded = false,
    this.size = 30,
  });

  final bool done;
  final bool exceeded;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final label = exceeded
        ? 'Limită depășită'
        : done
            ? 'Bifat azi'
            : 'Nebifat azi';
    return Semantics(
      label: label,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _GoalTickPainter(
            fillProgress: done && !exceeded ? 1.0 : 0.0,
            leafProgress: done && !exceeded ? 1.0 : 0.0,
            exceeded: exceeded,
            ringColor: exceeded
                ? tokens.danger
                : tokens.mutedInk.withValues(alpha: 0.45),
            fillColor: tokens.success,
            checkColor: tokens.onSuccess,
            dangerColor: tokens.danger,
            surfaceColor: tokens.surface,
          ),
        ),
      ),
    );
  }
}

/// Interactive custom goal tick control for activity goals.
///
/// Choreography (single [AnimationController], wrapped in [RepaintBoundary]):
/// - 0..250 ms (`HermesMotion.easeOut`): organic circle fills with Salvie and
///   strokes a crisp rounded checkmark.
/// - 250..650 ms (`HermesMotion.easeOut`): a tiny Salvie leaf sprouts from the
///   top-right rim of the circle (scale + fade + gentle unfurl).
///
/// Skips all animation immediately when `MediaQuery.disableAnimations` is true.
class GoalCheckinControl extends StatefulWidget {
  const GoalCheckinControl({
    super.key,
    required this.done,
    required this.onTap,
  });

  final bool done;
  final VoidCallback? onTap;

  @override
  State<GoalCheckinControl> createState() => GoalCheckinControlState();
}

@visibleForTesting
class GoalCheckinControlState extends State<GoalCheckinControl>
    with SingleTickerProviderStateMixin {
  static final Duration _totalDuration =
      HermesMotion.tickFill + HermesMotion.leafSprout;
  static final double _fillSplit =
      HermesMotion.tickFill.inMilliseconds / _totalDuration.inMilliseconds;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _totalDuration,
    value: widget.done ? 1.0 : 0.0,
  );

  late final Animation<double> _fillAnimation = CurvedAnimation(
    parent: _controller,
    curve: Interval(0.0, _fillSplit, curve: HermesMotion.easeOut),
  );

  late final Animation<double> _leafAnimation = CurvedAnimation(
    parent: _controller,
    curve: Interval(_fillSplit, 1.0, curve: HermesMotion.easeOut),
  );

  /// Exposed for widget tests to verify animation start and reduced-motion skip.
  @visibleForTesting
  bool get isAnimating => _controller.isAnimating;

  @visibleForTesting
  double get animationValue => _controller.value;

  @override
  void didUpdateWidget(GoalCheckinControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.done == widget.done) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.value = widget.done ? 1.0 : 0.0;
    } else if (widget.done) {
      _controller.forward(from: 0.0);
    } else {
      _controller.animateBack(
        0.0,
        duration: HermesMotion.quick,
        curve: HermesMotion.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = HermesTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isDone = widget.done;

    final pillBg = isDone
        ? tokens.success.withValues(alpha: isDark ? 0.22 : 0.18)
        : tokens.action.withValues(alpha: isDark ? 0.18 : 0.08);
    final pillBorder = isDone
        ? tokens.success.withValues(alpha: isDark ? 0.55 : 0.65)
        : tokens.outline;
    final labelColor = isDone ? tokens.successInk : tokens.ink;

    return RepaintBoundary(
      child: HermesPressable(
        enabled: !isDone && widget.onTap != null,
        child: Semantics(
          button: !isDone,
          toggled: isDone,
          label: isDone ? 'Bifat azi' : 'Bifează azi',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isDone ? null : widget.onTap,
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : HermesMotion.quick,
                curve: HermesMotion.easeOut,
                padding: const EdgeInsets.fromLTRB(
                  HermesSpace.s + 2,
                  HermesSpace.s,
                  HermesSpace.m + 2,
                  HermesSpace.s,
                ),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: pillBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 28,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => CustomPaint(
                          painter: _GoalTickPainter(
                            fillProgress: _fillAnimation.value,
                            leafProgress: _leafAnimation.value,
                            exceeded: false,
                            ringColor: tokens.ink.withValues(alpha: 0.45),
                            fillColor: tokens.success,
                            checkColor: tokens.onSuccess,
                            dangerColor: tokens.danger,
                            surfaceColor: tokens.surface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: HermesSpace.s + 2),
                    AnimatedSwitcher(
                      duration: reduceMotion ? Duration.zero : HermesMotion.quick,
                      switchInCurve: HermesMotion.easeOut,
                      switchOutCurve: HermesMotion.easeOut,
                      child: Text(
                        isDone ? 'Bifat azi' : 'Bifează azi',
                        key: ValueKey(isDone),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: labelColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalTickPainter extends CustomPainter {
  const _GoalTickPainter({
    required this.fillProgress,
    required this.leafProgress,
    required this.exceeded,
    required this.ringColor,
    required this.fillColor,
    required this.checkColor,
    required this.dangerColor,
    required this.surfaceColor,
  });

  final double fillProgress;
  final double leafProgress;
  final bool exceeded;
  final Color ringColor;
  final Color fillColor;
  final Color checkColor;
  final Color dangerColor;
  final Color surfaceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.46, size.height * 0.54);
    final radius = size.width * 0.38;

    if (exceeded) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = dangerColor.withValues(alpha: 0.14),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = dangerColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9,
      );
      final markPaint = Paint()
        ..color = dangerColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx, center.dy - radius * 0.42),
        Offset(center.dx, center.dy + radius * 0.08),
        markPaint,
      );
      canvas.drawCircle(
        Offset(center.dx, center.dy + radius * 0.42),
        1.3,
        Paint()..color = dangerColor,
      );
      return;
    }

    // Base unticked ring resting over the card surface.
    canvas.drawCircle(center, radius, Paint()..color = surfaceColor);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Color.lerp(ringColor, fillColor, fillProgress)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Phase 1 (~250 ms): organic Salvie fill expanding smoothly + drawn check.
    if (fillProgress > 0.001) {
      final fillScale = 0.52 + 0.48 * fillProgress;
      canvas.drawCircle(
        center,
        radius * fillScale,
        Paint()..color = fillColor.withValues(alpha: fillProgress.clamp(0.0, 1.0)),
      );

      final checkPath = Path()
        ..moveTo(center.dx - radius * 0.42, center.dy + radius * 0.02)
        ..lineTo(center.dx - radius * 0.10, center.dy + radius * 0.34)
        ..lineTo(center.dx + radius * 0.44, center.dy - radius * 0.28);

      final metric = checkPath.computeMetrics().first;
      final drawT = ((fillProgress - 0.18) / 0.82).clamp(0.0, 1.0);
      if (drawT > 0) {
        final partial = metric.extractPath(0, metric.length * drawT);
        canvas.drawPath(
          partial,
          Paint()
            ..color = checkColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    // Phase 2 (~400 ms): tiny Salvie leaf sprouting from the top-right rim.
    if (leafProgress > 0.001) {
      final opacity = leafProgress.clamp(0.0, 1.0);
      final scale = 0.55 + 0.45 * leafProgress;
      final lift = (1.0 - leafProgress) * 3.5;
      final tilt = -0.30 * (1.0 - leafProgress);

      final anchor = Offset(
        center.dx + radius * 0.62,
        center.dy - radius * 0.66 + lift,
      );

      canvas.save();
      canvas.translate(anchor.dx, anchor.dy);
      canvas.rotate(-math.pi * 0.28 + tilt);
      canvas.scale(scale);

      final leafLen = radius * 0.92;
      final leafWid = radius * 0.50;
      final leaf = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          leafLen * 0.28,
          -leafWid * 0.85,
          leafLen * 0.78,
          -leafWid * 0.65,
          leafLen,
          0,
        )
        ..cubicTo(
          leafLen * 0.78,
          leafWid * 0.65,
          leafLen * 0.28,
          leafWid * 0.85,
          0,
          0,
        )
        ..close();

      canvas.drawPath(
        leaf,
        Paint()..color = fillColor.withValues(alpha: opacity),
      );
      canvas.drawPath(
        leaf,
        Paint()
          ..color = checkColor.withValues(alpha: opacity * 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
      canvas.drawLine(
        Offset(leafLen * 0.14, 0),
        Offset(leafLen * 0.74, 0),
        Paint()
          ..color = checkColor.withValues(alpha: opacity * 0.42)
          ..strokeWidth = 0.9
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_GoalTickPainter old) =>
      old.fillProgress != fillProgress ||
      old.leafProgress != leafProgress ||
      old.exceeded != exceeded ||
      old.ringColor != ringColor ||
      old.fillColor != fillColor ||
      old.checkColor != checkColor ||
      old.dangerColor != dangerColor ||
      old.surfaceColor != surfaceColor;
}
