import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';
import '../theme.dart';
import 'mascot_view.dart';

/// The mascot in its little world: a sky that shows its mood (sun, clear,
/// pale, clouds, night) and a hill to stand on. When the state changes the
/// weather changes with it, so the whole place reacts, not only the face.
class MascotHabitat extends StatelessWidget {
  const MascotHabitat({
    super.key,
    required this.state,
    this.expression = MascotExpression.normal,
    this.height = 240,
    this.mascotSize = 130,
    this.onMascotTap,
    this.overlay,
    this.rounded = false,
    this.mascotLift = 0,
    this.speech = 0,
  });

  /// See [MascotView.speech].
  final int speech;

  /// Bottom part of the habitat hidden under another layer (the sheet of
  /// [HabitatScaffold]): the hill and the mascot sit above it.
  final double mascotLift;

  final MascotState state;
  final MascotExpression expression;
  final double height;
  final double mascotSize;
  final VoidCallback? onMascotTap;

  /// Placed in the top right corner (e.g. a settings button).
  final Widget? overlay;

  /// Rounded corners, for small habitats inside a page.
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : HermesMotion.mood;
    final brightness = Theme.of(context).brightness;
    final sky = skyFor(state, brightness: brightness);
    final skyDecoration = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: sky,
      ),
    );
    // Keep height fixed (never implicitly animated) so layout changes cannot
    // trigger a 600 ms resize bounce; only sky/hill colours and weather fade.
    final habitat = SizedBox(
      height: height,
      child: TweenAnimationBuilder<Decoration>(
        tween: DecorationTween(end: skyDecoration),
        duration: duration,
        curve: Curves.easeInOut,
        builder: (context, decoration, child) => DecoratedBox(
          decoration: decoration,
          child: child,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: duration,
                // SizedBox.expand: the switcher gives loose constraints, and a
                // CustomPaint without size would paint nothing.
                child: SizedBox.expand(
                  key: ValueKey(state),
                  child: CustomPaint(painter: _WeatherPainter(state)),
                ),
              ),
            ),
            Positioned.fill(
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: hillFor(state, brightness: brightness)),
                duration: duration,
                builder: (context, color, _) =>
                    CustomPaint(painter: _HillPainter(color ?? HermesColors.meadow, mascotLift)),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                // Feet on the hill, not floating above it.
                padding: EdgeInsets.only(bottom: (height - mascotLift) * 0.06 + mascotLift),
                child: MascotView(
                  state: state,
                  expression: expression,
                  size: mascotSize,
                  onTap: onMascotTap,
                  speech: speech,
                ),
              ),
            ),
            if (overlay != null)
              Positioned(
                top: 0,
                right: 0,
                child: SafeArea(child: overlay!),
              ),
          ],
        ),
      ),
    );
    if (!rounded) return habitat;
    return ClipRRect(borderRadius: BorderRadius.circular(24), child: habitat);
  }
}

class _HillPainter extends CustomPainter {
  _HillPainter(this.color, this.lift);

  final Color color;
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    final visible = size.height - lift;
    final top = visible * 0.8;
    final hill = Path()
      ..moveTo(0, top + visible * 0.06)
      ..quadraticBezierTo(size.width / 2, top - visible * 0.08,
          size.width, top + visible * 0.06)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hill, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HillPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.lift != lift;
}

/// Still on purpose: the mascot already moves, the sky only sets the mood.
class _WeatherPainter extends CustomPainter {
  _WeatherPainter(this.state);

  final MascotState state;

  @override
  void paint(Canvas canvas, Size size) {
    switch (state) {
      case MascotState.excited:
        _sun(canvas, size);
      case MascotState.happy:
        _cloud(canvas, Offset(size.width * 0.18, size.height * 0.24), size.height * 0.07,
            Colors.white.withValues(alpha: 0.9));
      case MascotState.neutral:
        _cloud(canvas, Offset(size.width * 0.8, size.height * 0.2), size.height * 0.06,
            Colors.white.withValues(alpha: 0.7));
      case MascotState.sad:
        const grey = Color(0xFF7D8B97);
        _cloud(canvas, Offset(size.width * 0.22, size.height * 0.2), size.height * 0.09, grey);
        _cloud(canvas, Offset(size.width * 0.78, size.height * 0.3), size.height * 0.07,
            grey.withValues(alpha: 0.8));
      case MascotState.sleepy:
        _night(canvas, size);
    }
  }

  void _sun(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.82, size.height * 0.24);
    final r = size.height * 0.09;
    final rays = Paint()
      ..color = HermesColors.sun.withValues(alpha: 0.6)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * pi / 4;
      final direction = Offset(cos(angle), sin(angle));
      canvas.drawLine(center + direction * r * 1.4, center + direction * r * 1.9, rays);
    }
    canvas.drawCircle(center, r, Paint()..color = HermesColors.sun);
  }

  void _cloud(Canvas canvas, Offset center, double r, Color color) {
    final paint = Paint()..color = color;
    canvas.drawCircle(center, r, paint);
    canvas.drawCircle(center + Offset(r * 1.1, r * 0.25), r * 0.8, paint);
    canvas.drawCircle(center - Offset(r * 1.1, -r * 0.3), r * 0.7, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(center.dx - r * 1.7, center.dy, center.dx + r * 1.8, center.dy + r * 1.0),
        Radius.circular(r * 0.5),
      ),
      paint,
    );
  }

  void _night(Canvas canvas, Size size) {
    // Fixed star field: the same sky every night, no random flicker.
    const stars = [
      Offset(0.08, 0.14), Offset(0.2, 0.32), Offset(0.33, 0.1), Offset(0.62, 0.18),
      Offset(0.9, 0.42), Offset(0.12, 0.5), Offset(0.48, 0.28), Offset(0.95, 0.12),
    ];
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    for (var i = 0; i < stars.length; i++) {
      canvas.drawCircle(
        Offset(stars[i].dx * size.width, stars[i].dy * size.height),
        i.isEven ? 1.6 : 1.1,
        paint,
      );
    }
    // Crescent moon: a full circle with a sky-coloured one taken out of it.
    final moon = Offset(size.width * 0.78, size.height * 0.24);
    final r = size.height * 0.07;
    canvas.saveLayer(Rect.fromCircle(center: moon, radius: r * 2), Paint());
    canvas.drawCircle(moon, r, Paint()..color = const Color(0xFFFFF1C1));
    canvas.drawCircle(moon + Offset(r * 0.45, -r * 0.3), r * 0.85,
        Paint()..blendMode = BlendMode.clear);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WeatherPainter oldDelegate) => oldDelegate.state != state;
}
