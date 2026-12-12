import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Maximum comfortable reading width on tablets, foldables, or landscape panes.
const double kHermesMaxContentWidth = 640;

/// Single, calm entrance for the one focal element on a screen.
///
/// Uses a single [AnimationController] with [FadeTransition] + [SlideTransition]
/// (compositor-friendly, under 300 ms, ease-out) and renders [child] directly
/// when reduced motion (`MediaQuery.disableAnimations`) is active.
class HermesEntrance extends StatefulWidget {
  const HermesEntrance({
    super.key,
    required this.child,
    this.slideOffset = 0.03,
  });

  final Widget child;

  /// Subtle vertical slide fraction (kept small so motion feels grounded).
  final double slideOffset;

  @override
  State<HermesEntrance> createState() => _HermesEntranceState();
}

class _HermesEntranceState extends State<HermesEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: HermesMotion.page,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: HermesMotion.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: Offset(0, widget.slideOffset),
    end: Offset.zero,
  ).animate(_opacity);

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

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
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
  void didUpdateWidget(HermesPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final active = widget.enabled && !reduceMotion;

    // Keep the subtree structure stable across `enabled` toggles so child
    // implicit animations (e.g. GoalCheckinControl pill color & label) never
    // lose their State and snap when a control transitions to done.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: active ? (_) => _setPressed(true) : null,
      onPointerUp: active ? (_) => _setPressed(false) : null,
      onPointerCancel: active ? (_) => _setPressed(false) : null,
      child: AnimatedScale(
        scale: active && _pressed ? 0.97 : 1.0,
        duration: reduceMotion ? Duration.zero : HermesMotion.press,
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
