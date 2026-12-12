import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';

/// Short-lived faces the mascot makes on top of its [MascotState], because of
/// something the user is doing right now (not something the backend decided).
enum MascotExpression {
  /// Just the face of the current state.
  normal,

  /// The user tapped it: happy squint and a little jump.
  poked,

  /// Waiting for the backend's answer: eyes up, small thinking mouth.
  thinking,

  /// The user is typing to it: eyes on the keyboard.
  listening,

  /// The user is typing a password: eyes shut, so it doesn't peek.
  shy,
}

/// Draws the mascot, an original round critter with pointy ears, in code.
/// No image files: every state is the same drawing with a different face,
/// colour and small extras (sparkles, tear, Zzz).
///
/// Everything is measured in fractions of the width, so it scales to any size.
class MascotPainter extends CustomPainter {
  MascotPainter({
    required this.state,
    this.expression = MascotExpression.normal,
    this.time = 0,
    this.blink = 0,
    this.hop = 0,
  });

  final MascotState state;
  final MascotExpression expression;

  /// 0..1, loops. Drives breathing and the floating extras.
  final double time;

  /// 0 = eyes open, 1 = eyes shut.
  final double blink;

  /// 0..1, how high the mascot is jumping right now.
  final double hop;

  /// Gloomy states lose colour: the mascot looks tired after a lot of screen time.
  static Color bodyColorFor(MascotState state) {
    switch (state) {
      case MascotState.excited:
        return const Color(0xFF2FB89A);
      case MascotState.happy:
        return const Color(0xFF3FA796);
      case MascotState.neutral:
        return const Color(0xFF5E9E93);
      case MascotState.sad:
        return const Color(0xFF7D95A3);
      case MascotState.sleepy:
        return const Color(0xFF8E8FB5);
    }
  }

  static const _ink = Color(0xFF203A36);
  static const _cheek = Color(0xFFFF9E96);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final wave = sin(time * 2 * pi);
    final breath = state == MascotState.sleepy ? wave * 1.6 : wave;
    final droop = state == MascotState.sad ? 0.03 * w : 0.0;
    final lift = hop * 0.14 * w;
    final dy = droop - lift + breath * 0.008 * w;

    _shadow(canvas, w);
    canvas.save();
    canvas.translate(0, dy);
    final body = bodyColorFor(state);
    _ears(canvas, w, body);
    _body(canvas, w, body, breath);
    _face(canvas, w);
    canvas.restore();
    _extras(canvas, w, dy);
  }

  void _shadow(Canvas canvas, double w) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, 0.93 * w),
        width: 0.52 * w * (1 - hop * 0.35),
        height: 0.06 * w,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.12 * (1 - hop * 0.5)),
    );
  }

  void _ears(Canvas canvas, double w, Color body) {
    // Ears hang down when the mascot is low on energy.
    final tired = state == MascotState.sad || state == MascotState.sleepy;
    final tilt = tired ? 0.45 : 0.12;
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(w / 2 + side * 0.2 * w, 0.36 * w);
      canvas.rotate(side * tilt);
      final ear = Path()
        ..moveTo(-0.11 * w, 0.04 * w)
        ..quadraticBezierTo(-0.04 * w, -0.2 * w, 0, -0.21 * w)
        ..quadraticBezierTo(0.04 * w, -0.2 * w, 0.11 * w, 0.04 * w)
        ..close();
      canvas.drawPath(ear, Paint()..color = body);
      canvas.scale(0.55);
      canvas.translate(0, 0.02 * w);
      canvas.drawPath(
        ear,
        Paint()..color = Color.lerp(body, Colors.white, 0.45)!,
      );
      canvas.restore();
    }
  }

  void _body(Canvas canvas, double w, Color body, double breath) {
    final rect = Rect.fromCenter(
      center: Offset(w / 2, 0.6 * w),
      width: 0.72 * w * (1 + breath * 0.015),
      height: 0.62 * w * (1 - breath * 0.015),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.9,
          colors: [Color.lerp(body, Colors.white, 0.25)!, body],
        ).createShader(rect),
    );
    // Lighter belly.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, 0.8 * w),
        width: 0.36 * w,
        height: 0.18 * w,
      ),
      Paint()..color = Color.lerp(body, Colors.white, 0.55)!,
    );
  }

  void _face(Canvas canvas, double w) {
    final ink = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.025 * w
      ..strokeCap = StrokeCap.round;
    final cheeky = state == MascotState.happy ||
        state == MascotState.excited ||
        expression == MascotExpression.poked;
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w / 2 + side * 0.23 * w, 0.62 * w),
          width: 0.1 * w,
          height: 0.06 * w,
        ),
        // Opaque mix with the body: a see-through pink over green looks muddy.
        Paint()
          ..color = Color.lerp(bodyColorFor(state), _cheek, cheeky ? 0.85 : 0.4)!,
      );
      _eye(canvas, w, side, ink);
    }
    if (state == MascotState.sad && expression == MascotExpression.normal) {
      _sadBrows(canvas, w, ink);
    }
    _mouth(canvas, w, ink);
  }

  /// Where the pupils look, in fractions of the width.
  Offset get _gaze {
    switch (expression) {
      case MascotExpression.thinking:
        return const Offset(0.015, -0.02);
      case MascotExpression.listening:
        return const Offset(0, 0.02);
      default:
        return Offset.zero;
    }
  }

  void _eye(Canvas canvas, double w, double side, Paint ink) {
    final center = Offset(w / 2 + side * 0.13 * w, 0.53 * w);
    final happySquint = expression == MascotExpression.poked ||
        (state == MascotState.excited && expression == MascotExpression.normal);
    if (happySquint || expression == MascotExpression.shy) {
      // ^ ^
      final path = Path()
        ..moveTo(center.dx - 0.05 * w, center.dy + 0.02 * w)
        ..quadraticBezierTo(
            center.dx, center.dy - 0.05 * w, center.dx + 0.05 * w, center.dy + 0.02 * w);
      canvas.drawPath(path, ink);
      return;
    }
    final sleeping =
        state == MascotState.sleepy && expression == MascotExpression.normal;
    final openness = sleeping ? 0.0 : 1 - blink;
    if (openness < 0.2) {
      // Closed: a small curve, like a sleeping smile.
      final path = Path()
        ..moveTo(center.dx - 0.05 * w, center.dy)
        ..quadraticBezierTo(
            center.dx, center.dy + 0.035 * w, center.dx + 0.05 * w, center.dy);
      canvas.drawPath(path, ink);
      return;
    }
    final eye = center + _gaze * w;
    final small = state == MascotState.sad ? 0.85 : 1.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: eye,
        width: 0.1 * w * small,
        height: 0.12 * w * small * openness,
      ),
      Paint()..color = _ink,
    );
    canvas.drawCircle(
      eye + Offset(0.018 * w, -0.025 * w * openness),
      0.018 * w,
      Paint()..color = Colors.white,
    );
  }

  void _sadBrows(Canvas canvas, double w, Paint ink) {
    final thin = Paint()
      ..color = ink.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.018 * w
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final x = w / 2 + side * 0.13 * w;
      // Inner end higher than the outer one: worried look.
      canvas.drawLine(
        Offset(x - side * 0.05 * w, 0.43 * w),
        Offset(x + side * 0.05 * w, 0.46 * w),
        thin,
      );
    }
  }

  void _mouth(Canvas canvas, double w, Paint ink) {
    final cx = w / 2;
    final y = 0.65 * w;
    if (expression == MascotExpression.thinking) {
      canvas.drawLine(Offset(cx - 0.01 * w, y), Offset(cx + 0.04 * w, y - 0.01 * w), ink);
      return;
    }
    if (expression == MascotExpression.shy) {
      canvas.drawCircle(Offset(cx, y), 0.015 * w, Paint()..color = _ink);
      return;
    }
    if (expression == MascotExpression.poked || state == MascotState.excited) {
      // Open "D" mouth with a tongue.
      final mouth = Path()
        ..moveTo(cx - 0.07 * w, y - 0.01 * w)
        ..quadraticBezierTo(cx, y + 0.11 * w, cx + 0.07 * w, y - 0.01 * w)
        ..close();
      canvas.drawPath(mouth, Paint()..color = const Color(0xFF5B1F24));
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawCircle(Offset(cx, y + 0.06 * w), 0.04 * w,
          Paint()..color = const Color(0xFFFF7A85));
      canvas.restore();
      return;
    }
    switch (state) {
      case MascotState.happy:
        canvas.drawPath(
          Path()
            ..moveTo(cx - 0.06 * w, y)
            ..quadraticBezierTo(cx, y + 0.06 * w, cx + 0.06 * w, y),
          ink,
        );
      case MascotState.sad:
        canvas.drawPath(
          Path()
            ..moveTo(cx - 0.05 * w, y + 0.03 * w)
            ..quadraticBezierTo(cx, y - 0.02 * w, cx + 0.05 * w, y + 0.03 * w),
          ink,
        );
      case MascotState.sleepy:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, y + 0.01 * w), width: 0.035 * w, height: 0.045 * w),
          Paint()..color = _ink,
        );
      case MascotState.neutral:
      case MascotState.excited:
        canvas.drawLine(Offset(cx - 0.04 * w, y + 0.01 * w),
            Offset(cx + 0.04 * w, y + 0.01 * w), ink);
    }
  }

  /// Things that float around the mascot and don't move with its body.
  void _extras(Canvas canvas, double w, double dy) {
    if (expression != MascotExpression.normal &&
        expression != MascotExpression.poked) {
      return;
    }
    switch (state) {
      case MascotState.excited:
        _sparkles(canvas, w);
      case MascotState.sleepy:
        _snores(canvas, w);
      case MascotState.sad:
        _tear(canvas, w, dy);
      case MascotState.happy:
      case MascotState.neutral:
        break;
    }
  }

  void _sparkles(Canvas canvas, double w) {
    const spots = [
      Offset(0.12, 0.22),
      Offset(0.88, 0.3),
      Offset(0.1, 0.62),
      Offset(0.9, 0.7),
    ];
    for (var i = 0; i < spots.length; i++) {
      // Each sparkle twinkles at its own moment.
      final pulse = (sin((time + i / spots.length) * 2 * pi) + 1) / 2;
      final r = (0.025 + 0.035 * pulse) * w;
      final c = Offset(spots[i].dx * w, spots[i].dy * w);
      final star = Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
        ..close();
      canvas.drawPath(
        star,
        Paint()..color = const Color(0xFFFFC94A).withValues(alpha: 0.4 + 0.6 * pulse),
      );
    }
  }

  void _snores(Canvas canvas, double w) {
    for (var i = 0; i < 3; i++) {
      // Three Zs rising and fading, one after the other.
      final t = (time + i / 3) % 1;
      final text = TextPainter(
        text: TextSpan(
          text: 'z',
          style: TextStyle(
            fontSize: (0.08 + 0.06 * t) * w,
            fontWeight: FontWeight.bold,
            color: _ink.withValues(alpha: (1 - t) * 0.7),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset((0.7 + 0.12 * t) * w, (0.3 - 0.25 * t) * w));
    }
  }

  void _tear(Canvas canvas, double w, double dy) {
    final t = time % 1;
    final x = w / 2 - 0.15 * w;
    final y = 0.6 * w + dy + t * 0.18 * w;
    final r = 0.022 * w;
    final drop = Path()
      ..moveTo(x, y - 2 * r)
      ..quadraticBezierTo(x + r * 1.2, y, x, y + r)
      ..quadraticBezierTo(x - r * 1.2, y, x, y - 2 * r)
      ..close();
    canvas.drawPath(
      drop,
      Paint()..color = const Color(0xFF6EC6FF).withValues(alpha: 1 - t),
    );
  }

  @override
  bool shouldRepaint(MascotPainter oldDelegate) =>
      oldDelegate.state != state ||
      oldDelegate.expression != expression ||
      oldDelegate.time != time ||
      oldDelegate.blink != blink ||
      oldDelegate.hop != hop;
}
