import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Maximum comfortable reading width on tablets, foldables, or landscape panes.
const double kHermesMaxContentWidth = 640;

/// Discreet fade + short slide entrance for cards and list sections.
///
/// Uses `flutter_animate` with [HermesMotion] durations/curves and skips all
/// motion when reduced motion (`MediaQuery.disableAnimations`) is active.
/// Owns its [AnimationController] so no `Future.delayed` timer is ever left
/// pending if a screen unmounts immediately after mounting.
class HermesEntrance extends StatefulWidget {
  const HermesEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.slideOffset = 0.04,
  });

  final Widget child;

  /// Position in a small staggered group; capped so lists never feel sluggish.
  final int index;

  /// Relative vertical slide distance (fraction of widget height).
  final double slideOffset;

  @override
  State<HermesEntrance> createState() => _HermesEntranceState();
}

class _HermesEntranceState extends State<HermesEntrance>
    with SingleTickerProviderStateMixin {
  late final Duration _delay = HermesMotion.stagger * widget.index.clamp(0, 6);
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + HermesMotion.page,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controller.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) return widget.child;

    return widget.child
        .animate(controller: _controller, autoPlay: false)
        .fadeIn(
          delay: _delay,
          duration: HermesMotion.quick,
          curve: HermesMotion.easeOut,
        )
        .slideY(
          delay: _delay,
          begin: widget.slideOffset,
          end: 0,
          duration: HermesMotion.page,
          curve: HermesMotion.easeOut,
        );
  }
}

/// Subtle tactile press feedback (`scale(0.97)`) for interactive controls.
///
/// Respects `MediaQuery.disableAnimations` so reduced-motion users experience
/// no scale jump.
class HermesPressable extends StatefulWidget {
  const HermesPressable({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<HermesPressable> createState() => _HermesPressableState();
}

class _HermesPressableState extends State<HermesPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.enabled || reduceMotion) return widget.child;

    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: HermesMotion.press,
        curve: HermesMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Centers and constrains scrollable content on wide screens while keeping full
/// width on phones.
class HermesContentWidth extends StatelessWidget {
  const HermesContentWidth({
    super.key,
    required this.child,
    this.maxWidth = kHermesMaxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
