import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';
import 'mascot_painter.dart';

export 'mascot_painter.dart' show MascotExpression;

/// The mascot, alive: it breathes, blinks, jumps when its state changes and
/// giggles when tapped. The [state] comes from the backend (`/stats` or
/// `/chat`); the [expression] comes from what the user is doing right now.
class MascotView extends StatefulWidget {
  const MascotView({
    super.key,
    required this.state,
    this.size = 96,
    this.message,
    this.expression = MascotExpression.normal,
    this.animated = true,
    this.onTap,
  });

  final MascotState state;
  final double size;

  /// Optional line the mascot says under the image.
  final String? message;

  final MascotExpression expression;

  /// False for small static copies (chat avatars), so a long chat doesn't
  /// run dozens of animations.
  final bool animated;

  /// Called after the mascot's own reaction to a tap.
  final VoidCallback? onTap;

  @override
  State<MascotView> createState() => _MascotViewState();
}

class _MascotViewState extends State<MascotView> with TickerProviderStateMixin {
  /// Loops forever: breathing, blinking, floating extras.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// One jump, on a tap or when the state changes.
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  bool _poked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateIdle();
  }

  @override
  void didUpdateWidget(MascotView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateIdle();
    // A new mood is news: the mascot reacts to it instead of just switching.
    if (oldWidget.state != widget.state && _canAnimate) _jump.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    _jump.dispose();
    super.dispose();
  }

  bool get _canAnimate =>
      widget.animated && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  void _updateIdle() {
    if (_canAnimate && !_idle.isAnimating) {
      _idle.repeat();
    } else if (!_canAnimate && _idle.isAnimating) {
      _idle.stop();
    }
  }

  Future<void> _poke() async {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
    if (!_canAnimate) return;
    setState(() => _poked = true);
    await _jump.forward(from: 0);
    if (mounted) setState(() => _poked = false);
  }

  /// Two quick blinks every loop, at fixed moments, so no timers are needed.
  double _blinkAt(double t) {
    for (final start in const [0.3, 0.85]) {
      final local = (t - start) / 0.04;
      if (local >= 0 && local <= 1) return sin(local * pi);
    }
    return 0;
  }

  /// Excited means it can't stay still: small hops on top of the big jump.
  double _hopAt(double t) {
    final jump = sin(_jump.value * pi) * (1 - _jump.value * 0.3);
    final bounce = widget.state == MascotState.excited
        ? (sin(t * 4 * pi).abs() * 0.35)
        : 0.0;
    return max(jump, bounce);
  }

  @override
  Widget build(BuildContext context) {
    final expression = _poked ? MascotExpression.poked : widget.expression;
    final mascot = Semantics(
      label: 'Mascota: ${widget.state.label}',
      image: true,
      child: GestureDetector(
        onTap: _poke,
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_idle, _jump]),
            builder: (context, _) {
              final t = _idle.value;
              return CustomPaint(
                painter: MascotPainter(
                  state: widget.state,
                  expression: expression,
                  time: t,
                  blink: _blinkAt(t),
                  hop: _hopAt(t),
                ),
              );
            },
          ),
        ),
      ),
    );
    final message = widget.message;
    if (message == null) return mascot;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        mascot,
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            message,
            key: ValueKey(message),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}
