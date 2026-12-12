import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';
import '../theme.dart';
import 'mascot_habitat.dart';
import 'mascot_view.dart';

/// The layout of every mascot screen (home, chat, login, onboarding): the
/// mascot's sky on top, and the content on a warm organic sheet that slides
/// over the sky's bottom edge.
///
/// Locks the habitat's height and position on portrait phones while the soft
/// keyboard opens or closes, so the sky, hill and mascot stay completely still
/// and only the sheet content moves above the keyboard.
class HabitatScaffold extends StatefulWidget {
  const HabitatScaffold({
    super.key,
    required this.state,
    required this.child,
    this.expression = MascotExpression.normal,
    this.skyFraction = 0.38,
    this.mascotFraction = 0.5,
    this.overlay,
    this.speech = 0,
    this.leadingOverlay,
    this.onMascotLongPress,
  });

  /// See [MascotView.speech].
  final int speech;

  final MascotState state;
  final MascotExpression expression;
  final Widget child;

  /// How much of the screen height the sky takes.
  final double skyFraction;

  /// Mascot size as a fraction of the sky's height.
  final double mascotFraction;

  /// Top-right corner of the sky (a settings button, "skip").
  final Widget? overlay;

  /// Top-left corner of the sky (e.g. a demo badge).
  final Widget? leadingOverlay;

  /// Optional hidden long-press handler over the mascot habitat.
  final VoidCallback? onMascotLongPress;

  @override
  State<HabitatScaffold> createState() => _HabitatScaffoldState();
}

class _HabitatScaffoldState extends State<HabitatScaffold> {
  /// How far the sheet covers the bottom of the sky.
  static const double _overlap = HermesRadius.sheet;

  /// Minimum height kept for the interactive sheet when the keyboard is open
  /// on very compact or landscape screens (enough for quick replies + input).
  static const double _minCompactSheetHeight = 130.0;

  double? _stableHeight;
  double? _stableWidth;
  double? _stableViewportHeight;
  bool _estimatedFromKeyboard = false;

  double _keyboardInset(BuildContext context) {
    final mqInset = MediaQuery.maybeViewInsetsOf(context)?.bottom ?? 0.0;
    final view = View.maybeOf(context);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final viewInset =
        view == null || dpr <= 0 ? 0.0 : view.viewInsets.bottom / dpr;
    return math.max(mqInset, viewInset);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final viewportHeight = MediaQuery.sizeOf(context).height;

    return LayoutBuilder(
      builder: (builderContext, constraints) {
        // Read live insets inside LayoutBuilder so a parent Scaffold resizing
        // constraints never sees a stale keyboardInset == 0.
        final keyboardInset = _keyboardInset(builderContext);
        final widthChanged = _stableWidth == null ||
            (_stableWidth! - constraints.maxWidth).abs() > 0.5;
        final viewportHeightChanged = _stableViewportHeight == null ||
            (_stableViewportHeight! - viewportHeight).abs() > 0.5;

        // Only update the resting height on mount, orientation/width change,
        // genuine window resize without a keyboard, settling an initial
        // keyboard-open estimate, or growth when resting. Never shrink it
        // because of soft-keyboard insets (even if an ancestor Scaffold
        // consumed MediaQuery.viewInsets or metrics settle a frame early).
        final shouldUpdateRestingHeight = _stableHeight == null ||
            widthChanged ||
            (keyboardInset <= 0 &&
                (viewportHeightChanged ||
                    _estimatedFromKeyboard ||
                    constraints.maxHeight > _stableHeight!));

        if (shouldUpdateRestingHeight) {
          _stableWidth = constraints.maxWidth;
          _stableViewportHeight = viewportHeight;
          if (keyboardInset > 0 && (_stableHeight == null || widthChanged)) {
            // Mounted while keyboard is already open: reconstruct the resting
            // height so the habitat never starts shrunken.
            _stableHeight = math.min(
              viewportHeight,
              constraints.maxHeight + keyboardInset,
            );
            _estimatedFromKeyboard = true;
          } else {
            _stableHeight = constraints.maxHeight;
            _estimatedFromKeyboard = false;
          }
        }

        // Fixed habitat height derived from the resting viewport (independent
        // of soft keyboard insets), so MascotHabitat never resizes mid-IME.
        final fullSkyHeight =
            (_stableHeight! * widget.skyFraction).clamp(160.0, 420.0);

        // On portrait phones the sheet keeps plenty of room below the sky, so
        // the sky, hill and mascot never move (habitatTop == 0). Only on very
        // compact / landscape screens where less than _minCompactSheetHeight
        // remains do we shift the rigid habitat+sheet pair up 1:1 with the IME
        // (no stacked implicit animation that would lag or bounce on close).
        final remainingSheet = constraints.maxHeight - fullSkyHeight;
        final visibleSkyHeight = remainingSheet < _minCompactSheetHeight
            ? math.max(0.0, constraints.maxHeight - _minCompactSheetHeight)
            : fullSkyHeight;
        final habitatTop = visibleSkyHeight - fullSkyHeight;

        final Widget habitat = MascotHabitat(
          state: widget.state,
          expression: widget.expression,
          height: fullSkyHeight + _overlap,
          mascotSize: fullSkyHeight * widget.mascotFraction,
          overlay: widget.overlay,
          // Feet stay on the hill above the sheet's edge.
          mascotLift: _overlap,
          speech: widget.speech,
        );

        return ClipRect(
          child: Stack(
            children: [
              Positioned(
                top: habitatTop,
                left: 0,
                right: 0,
                child: widget.onMascotLongPress == null
                    ? habitat
                    : GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onLongPress: widget.onMascotLongPress,
                        child: habitat,
                      ),
              ),
              if (widget.leadingOverlay != null)
                Positioned(
                  top: 0,
                  left: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        left: HermesSpace.m,
                        top: HermesSpace.s,
                      ),
                      child: widget.leadingOverlay!,
                    ),
                  ),
                ),
              Positioned(
                top: visibleSkyHeight,
                left: 0,
                right: 0,
                bottom: 0,
                // Material, not a coloured box: list tiles and buttons on the
                // sheet need it to show their tap ripples.
                child: Material(
                  color: tokens.sheet,
                  elevation: 2,
                  shadowColor: tokens.ink.withValues(alpha: 0.14),
                  surfaceTintColor: Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(HermesRadius.sheet),
                    ),
                  ),
                  child: widget.child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
