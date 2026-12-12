import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../theme.dart';

/// Pull-to-refresh wrapper with a calm, token-coloured rotating arrow indicator.
///
/// Replaces the fast stock Material spinner with a steady linear rotation
/// (`HermesMotion.refreshRotation`, 1.2 s per full turn) coloured strictly from
/// [HermesTokens]. Respects `MediaQuery.disableAnimations` by keeping the arrow
/// stationary while refreshing.
class HermesRefreshIndicator extends StatefulWidget {
  const HermesRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.displacement = 16,
    this.triggerDistance = 76,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final double displacement;
  final double triggerDistance;

  @override
  State<HermesRefreshIndicator> createState() => HermesRefreshIndicatorState();
}

@visibleForTesting
class HermesRefreshIndicatorState extends State<HermesRefreshIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: HermesMotion.refreshRotation,
  );

  double _pullOffset = 0;
  bool _dragging = false;
  bool _refreshing = false;
  bool _armedHapticFired = false;

  /// Exposed for widget tests to verify linear 1.2 s rotation timing & state.
  @visibleForTesting
  Duration get rotationDuration => _spinController.duration!;

  @visibleForTesting
  bool get isRefreshing => _refreshing;

  @visibleForTesting
  bool get isSpinning => _spinController.isAnimating;

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollStartNotification) {
      if (!_refreshing && notification.metrics.extentBefore <= 0) {
        _dragging = true;
        _armedHapticFired = false;
      }
      return false;
    }

    if (notification is OverscrollNotification) {
      if (_refreshing) return false;
      if (!_dragging && notification.metrics.extentBefore <= 0) {
        _dragging = true;
      }
      if (_dragging &&
          notification.overscroll < 0 &&
          notification.metrics.extentBefore <= 0) {
        final maxPull = widget.triggerDistance * 1.35;
        final next =
            (_pullOffset - notification.overscroll * 0.55).clamp(0.0, maxPull);
        _updatePull(next);
      }
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      if (_refreshing || !_dragging) return false;
      final pixels = notification.metrics.pixels;
      if (pixels < 0) {
        final maxPull = widget.triggerDistance * 1.35;
        _updatePull((-pixels * 0.7).clamp(0.0, maxPull));
      } else if (_pullOffset > 0 && (notification.scrollDelta ?? 0) > 0) {
        _updatePull((_pullOffset - notification.scrollDelta!).clamp(0.0, 999));
      }
      // Finger lifted during an overscroll / fling release.
      if (notification.dragDetails == null && _pullOffset > 0) {
        _finishDrag();
      }
      return false;
    }

    if (notification is ScrollEndNotification) {
      if (_dragging) {
        _finishDrag();
      }
      return false;
    }

    return false;
  }

  void _updatePull(double next) {
    if ((next - _pullOffset).abs() < 0.5) return;
    if (next >= widget.triggerDistance && !_armedHapticFired) {
      _armedHapticFired = true;
      HapticFeedback.selectionClick();
    }
    setState(() => _pullOffset = next);
  }

  void _finishDrag() {
    _dragging = false;
    if (_pullOffset >= widget.triggerDistance && !_refreshing) {
      _startRefresh();
    } else if (_pullOffset > 0) {
      setState(() => _pullOffset = 0);
    }
  }

  /// Starts a refresh cycle programmatically (used by pull release and tests).
  Future<void> _startRefresh() async {
    if (_refreshing) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() {
      _refreshing = true;
      _pullOffset = widget.triggerDistance;
    });
    if (!reduceMotion) {
      _spinController.repeat();
    }
    try {
      await widget.onRefresh();
    } finally {
      _spinController.stop();
      _spinController.reset();
      if (mounted) {
        setState(() {
          _refreshing = false;
          _pullOffset = 0;
        });
      }
    }
  }

  @visibleForTesting
  Future<void> triggerRefreshForTest() => _startRefresh();

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final progress = (_pullOffset / widget.triggerDistance).clamp(0.0, 1.0);
    final visible = _refreshing || _pullOffset > 2;
    final topOffset = _refreshing
        ? widget.displacement
        : widget.displacement - 28 * (1.0 - progress);
    final opacity = _refreshing ? 1.0 : progress.clamp(0.0, 1.0);
    final animDuration =
        (_dragging || reduceMotion) ? Duration.zero : HermesMotion.quick;

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScroll,
      child: Stack(
        children: [
          widget.child,
          if (visible)
            AnimatedPositioned(
              duration: animDuration,
              curve: HermesMotion.easeOut,
              top: topOffset,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: AnimatedOpacity(
                    duration: animDuration,
                    curve: HermesMotion.easeOut,
                    opacity: opacity,
                    child: RepaintBoundary(
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: tokens.outline),
                          boxShadow: [
                            BoxShadow(
                              color: tokens.ink.withValues(
                                alpha: isDark ? 0.30 : 0.12,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: RotationTransition(
                            turns: _refreshing && !reduceMotion
                                ? _spinController
                                : AlwaysStoppedAnimation<double>(
                                    reduceMotion ? 0.0 : progress * 0.75,
                                  ),
                            child: PhosphorIcon(
                              PhosphorIconsDuotone.arrowsClockwise,
                              size: 21,
                              color: tokens.accentStrong,
                              duotoneSecondaryOpacity: 0.25,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Top-bar refresh icon button whose arrow rotates calmly at 1.2 s linear while
/// the refresh callback runs. Respects `MediaQuery.disableAnimations`.
class HermesRefreshButton extends StatefulWidget {
  const HermesRefreshButton({
    super.key,
    required this.onRefresh,
    this.color,
    this.tooltip = 'Reîmprospătează',
  });

  final Future<void> Function() onRefresh;
  final Color? color;
  final String tooltip;

  @override
  State<HermesRefreshButton> createState() => HermesRefreshButtonState();
}

@visibleForTesting
class HermesRefreshButtonState extends State<HermesRefreshButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: HermesMotion.refreshRotation,
  );

  bool _refreshing = false;

  @visibleForTesting
  Duration get rotationDuration => _controller.duration!;

  @visibleForTesting
  bool get isSpinning => _controller.isAnimating;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handlePressed() async {
    if (_refreshing) return;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() => _refreshing = true);
    if (!reduceMotion) {
      _controller.repeat();
    }
    try {
      await widget.onRefresh();
    } finally {
      _controller.stop();
      _controller.reset();
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final iconColor = widget.color ?? tokens.ink;
    return IconButton(
      onPressed: _handlePressed,
      tooltip: widget.tooltip,
      color: iconColor,
      icon: RotationTransition(
        turns: _controller,
        child: PhosphorIcon(
          PhosphorIconsDuotone.arrowsClockwise,
          size: 22,
          color: iconColor,
          duotoneSecondaryOpacity: 0.25,
        ),
      ),
    );
  }
}
