import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';
import '../theme.dart';
import 'mascot_habitat.dart';
import 'mascot_view.dart';

/// The layout of every mascot screen (chat, login, onboarding): the mascot's
/// sky on top, and the content on a cream sheet that slides over the sky's
/// bottom edge. Two layers instead of a stack of identical cards.
class HabitatScaffold extends StatelessWidget {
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

  /// How far the sheet covers the bottom of the sky.
  static const double _overlap = HermesRadius.sheet;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Short screens (landscape, split screen) keep a usable sheet.
        final skyHeight = (constraints.maxHeight * skyFraction).clamp(160.0, 420.0);
        final Widget habitat = MascotHabitat(
          state: state,
          expression: expression,
          height: skyHeight + _overlap,
          mascotSize: skyHeight * mascotFraction,
          overlay: overlay,
          // Feet stay on the hill above the sheet's edge.
          mascotLift: _overlap,
          speech: speech,
        );
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: onMascotLongPress == null
                  ? habitat
                  : GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onLongPress: onMascotLongPress,
                      child: habitat,
                    ),
            ),
            if (leadingOverlay != null)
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
                    child: leadingOverlay!,
                  ),
                ),
              ),
            Positioned.fill(
              top: skyHeight,
              // Material, not a coloured box: list tiles and buttons on the
              // sheet need it to show their tap ripples.
              child: Material(
                color: tokens.sheet,
                elevation: 3,
                shadowColor: tokens.accent.withValues(alpha: 0.35),
                surfaceTintColor: Colors.transparent,
                clipBehavior: Clip.antiAlias,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(HermesRadius.sheet),
                  ),
                ),
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}
