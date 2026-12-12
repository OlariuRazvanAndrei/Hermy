import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';
import '../theme.dart';

/// What the mascot is doing right now, on top of its mood. The mood
/// ([MascotState]) comes from the backend; this comes from the app.
enum MascotExpression {
  /// Just the face of the current mood.
  normal,

  /// The user tapped it: it giggles and jumps.
  poked,

  /// Waiting for the backend's answer: eyes up, paw on the chin.
  thinking,

  /// The user is typing to it: eyes on the keyboard.
  listening,

  /// The user types a password: paws over its eyes.
  shy,

  /// It is saying something: the mouth moves.
  talking,
}

const String _assetFolder = 'lib/assets/mascot';

/// Every image the mascot uses, loaded once so a blink never flickers.
const List<String> kMascotAssets = [
  '$_assetFolder/neutral.webp',
  '$_assetFolder/happy.webp',
  '$_assetFolder/excited.webp',
  '$_assetFolder/sad.webp',
  '$_assetFolder/sleepy.webp',
  '$_assetFolder/neutral_blink.webp',
  '$_assetFolder/happy_blink.webp',
  '$_assetFolder/excited_blink.webp',
  '$_assetFolder/sad_blink.webp',
  '$_assetFolder/sleepy_blink.webp',
  '$_assetFolder/tapped.webp',
  '$_assetFolder/thinking.webp',
  '$_assetFolder/listening.webp',
  '$_assetFolder/shy.webp',
  '$_assetFolder/talking.webp',
];

/// Which image to show. Reactions replace the face, except that a sad or
/// sleepy mascot keeps its mood while thinking or listening: the mood comes
/// from the backend and should stay visible. Talking only animates the calm
/// faces, the others keep their expression and just bounce.
String mascotAsset(
  MascotState state,
  MascotExpression expression, {
  bool blink = false,
  bool mouthOpen = false,
}) {
  final gloomy = state == MascotState.sad || state == MascotState.sleepy;
  final calm = state == MascotState.neutral || state == MascotState.happy;
  final reaction = switch (expression) {
    MascotExpression.poked => 'tapped',
    MascotExpression.shy => 'shy',
    MascotExpression.thinking when !gloomy => 'thinking',
    MascotExpression.listening when !gloomy => 'listening',
    MascotExpression.talking when calm => mouthOpen ? 'talking' : 'neutral',
    _ => null,
  };
  final name = reaction ?? (blink ? '${state.name}_blink' : state.name);
  return '$_assetFolder/$name.webp';
}

/// The mascot, alive: it breathes, blinks, jumps when its mood changes,
/// giggles when tapped and moves its mouth when it talks. The [state] comes
/// from the backend (`/stats` or `/chat`); the [expression] comes from what
/// the user is doing right now.
class MascotView extends StatefulWidget {
  const MascotView({
    super.key,
    required this.state,
    this.size = 96,
    this.message,
    this.expression = MascotExpression.normal,
    this.animated = true,
    this.onTap,
    this.speech = 0,
  });

  final MascotState state;
  final double size;

  /// Optional line the mascot says under the image.
  final String? message;

  final MascotExpression expression;

  /// False for small static copies, so a long list doesn't run dozens of
  /// animations.
  final bool animated;

  /// Called after the mascot's own reaction to a tap.
  final VoidCallback? onTap;

  /// Goes up each time the mascot says something new (the chat passes the
  /// number of its messages): it talks for a moment.
  final int speech;

  @override
  State<MascotView> createState() => _MascotViewState();
}

class _MascotViewState extends State<MascotView> with TickerProviderStateMixin {
  /// Loops forever: breathing, blinking, sparkles and "z"s.
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// One jump, on a tap or when the mood changes.
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  /// A short sentence: the mouth opens and closes while it runs.
  late final AnimationController _talk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  bool _poked = false;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateIdle();
    if (!_precached) {
      _precached = true;
      for (final asset in kMascotAssets) {
        precacheImage(AssetImage(asset), context);
      }
    }
  }

  @override
  void didUpdateWidget(MascotView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateIdle();
    if (!_canAnimate) return;
    // A new mood is news: the mascot reacts to it instead of just switching.
    if (oldWidget.state != widget.state) _jump.forward(from: 0);
    if (widget.speech > oldWidget.speech) _talk.forward(from: 0);
  }

  @override
  void dispose() {
    _idle.dispose();
    _jump.dispose();
    _talk.dispose();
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

  MascotExpression get _expression {
    if (_poked) return MascotExpression.poked;
    if (_talk.isAnimating && widget.expression == MascotExpression.normal) {
      return MascotExpression.talking;
    }
    return widget.expression;
  }

  /// Two quick blinks every loop, at fixed moments, so no timers are needed.
  bool _blinkAt(double t) => (t >= 0.30 && t < 0.335) || (t >= 0.85 && t < 0.885);

  /// About six syllables a second.
  bool _mouthOpenAt(double t) {
    final seconds = _talk.isAnimating ? _talk.value * 1.5 : t * 4;
    return (seconds * 6).floor().isEven;
  }

  /// Excited means it can't stay still: small hops on top of the big jump.
  double _hopAt(double t) {
    final jump = sin(_jump.value * pi) * (1 - _jump.value * 0.3);
    final bounce = widget.state == MascotState.excited
        ? (sin(t * 4 * pi).abs() * 0.35)
        : 0.0;
    return max(jump, bounce);
  }

  /// Sad and sleepy look a little greyer (#28): the same picture, less colour.
  static const _greyer = ColorFilter.matrix([
    0.80, 0.17, 0.03, 0, 0, //
    0.07, 0.90, 0.03, 0, 0,
    0.07, 0.17, 0.76, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  Widget _frame(double t) {
    final size = widget.size;
    final animate = _canAnimate;
    final expression = _expression;
    // Sad and sleepy have no thinking/listening/talking pictures: the
    // reaction is acted out with motion and a small drawing instead.
    final moodOnly = mascotAsset(widget.state, expression) ==
        mascotAsset(widget.state, MascotExpression.normal);
    final asset = mascotAsset(
      widget.state,
      expression,
      blink: animate && expression == MascotExpression.normal && _blinkAt(t),
      mouthOpen: animate && _mouthOpenAt(t),
    );
    final breath = animate ? sin(t * 4 * pi) : 0.0;
    var hop = animate ? _hopAt(t) : 0.0;
    var tilt = switch (expression) {
      MascotExpression.thinking => 0.05 + sin(t * 2 * pi) * 0.015,
      MascotExpression.listening => -0.04,
      _ => 0.0,
    };
    if (animate && moodOnly && expression == MascotExpression.listening) {
      // Slow nods: "I'm listening".
      tilt -= max(0.0, sin(t * 6 * pi)) * 0.06;
    }
    if (animate && moodOnly && expression == MascotExpression.talking) {
      // A small bounce on every syllable.
      hop = max(hop, _mouthOpenAt(t) ? 0.08 : 0.0);
    }

    Widget image = Image.asset(
      asset,
      width: size,
      height: size,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
    );
    if (widget.state == MascotState.sad || widget.state == MascotState.sleepy) {
      image = ColorFiltered(colorFilter: _greyer, child: image);
    }
    return CustomPaint(
      painter: _MascotExtrasPainter(state: widget.state, time: t, hop: hop, front: false),
      foregroundPainter: _MascotExtrasPainter(
        state: widget.state,
        time: t,
        hop: hop,
        front: true,
        thoughtBubble: moodOnly && expression == MascotExpression.thinking,
      ),
      child: Transform.translate(
        offset: Offset(0, -hop * size * 0.12),
        child: Transform(
          // Breathing stretches from the feet, like a real belly.
          alignment: const Alignment(0, 0.86),
          transform: Matrix4.diagonal3Values(1 - breath * 0.012, 1 + breath * 0.02, 1)
            ..rotateZ(tilt),
          child: image,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mascot = Semantics(
      label: 'Mascota: ${widget.state.label}',
      image: true,
      child: GestureDetector(
        onTap: _poke,
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_idle, _jump, _talk]),
            builder: (context, _) => _frame(_idle.value),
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

/// What the pictures don't have, so it can move: the ground shadow (behind),
/// sparkles when excited and floating "z"s when sleepy (in front).
class _MascotExtrasPainter extends CustomPainter {
  _MascotExtrasPainter({
    required this.state,
    required this.time,
    required this.hop,
    required this.front,
    this.thoughtBubble = false,
  });

  final MascotState state;
  final double time;
  final double hop;
  final bool front;

  /// Thinking, for moods that have no thinking picture.
  final bool thoughtBubble;

  @override
  void paint(Canvas canvas, Size size) {
    if (!front) {
      _shadow(canvas, size);
      return;
    }
    if (thoughtBubble) {
      _thought(canvas, size);
    } else if (state == MascotState.excited) {
      _sparkles(canvas, size);
    } else if (state == MascotState.sleepy) {
      _sleepyZs(canvas, size);
    }
  }

  /// Smaller and lighter while the mascot is in the air.
  void _shadow(Canvas canvas, Size size) {
    final width = size.width * 0.5 * (1 - hop * 0.3);
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.16 * (1 - hop * 0.5))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.02);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.925),
        width: width,
        height: width * 0.16,
      ),
      paint,
    );
  }

  void _sparkles(Canvas canvas, Size size) {
    const spots = [(0.13, 0.22, 0.0), (0.86, 0.16, 0.33), (0.9, 0.5, 0.66)];
    final paint = Paint()..color = HermesColors.sun;
    for (final (x, y, phase) in spots) {
      final twinkle = (sin((time + phase) * 2 * pi * 2) + 1) / 2;
      final radius = size.width * (0.025 + twinkle * 0.025);
      final center = Offset(size.width * x, size.height * y);
      final star = Path()
        ..moveTo(center.dx, center.dy - radius)
        ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
        ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
        ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
        ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
        ..close();
      canvas.drawPath(star, paint);
    }
  }

  /// A small cloud above the head with three dots appearing one by one,
  /// like "...". Two little circles lead from the head to the cloud.
  void _thought(Canvas canvas, Size size) {
    final bubble = Paint()..color = Colors.white.withValues(alpha: 0.95);
    final outline = Paint()
      ..color = const Color(0xFF7A5A43)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.008;
    final lift = -hop * size.height * 0.12;
    for (final (x, y, r) in const [(0.66, 0.2, 0.018), (0.72, 0.13, 0.028)]) {
      final center = Offset(size.width * x, size.height * y + lift);
      canvas.drawCircle(center, size.width * r, bubble);
      canvas.drawCircle(center, size.width * r, outline);
    }
    final cloud = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.84, size.height * 0.05 + lift),
        width: size.width * 0.26,
        height: size.width * 0.12,
      ),
      Radius.circular(size.width * 0.06),
    );
    canvas.drawRRect(cloud, bubble);
    canvas.drawRRect(cloud, outline);
    final dots = (time * 8).floor() % 4; // 0, 1, 2, 3 dots, then again
    final dot = Paint()..color = const Color(0xFF7A5A43);
    for (var index = 0; index < dots; index++) {
      canvas.drawCircle(
        Offset(size.width * (0.79 + index * 0.05), size.height * 0.05 + lift),
        size.width * 0.012,
        dot,
      );
    }
  }

  /// Three "z"s rising from the head and fading, one after the other.
  void _sleepyZs(Canvas canvas, Size size) {
    for (var index = 0; index < 3; index++) {
      final progress = (time + index / 3) % 1;
      final painter = TextPainter(
        text: TextSpan(
          text: 'z',
          // The mascot's own typeface, like its chat messages.
          style: headline(size: size.width * (0.08 + progress * 0.06)).copyWith(
            color: const Color(0xFFE8E6FF).withValues(alpha: 1 - progress),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(size.width * (0.74 + progress * 0.14), size.height * (0.2 - progress * 0.18)),
      );
    }
  }

  @override
  bool shouldRepaint(_MascotExtrasPainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.hop != hop ||
      oldDelegate.state != state ||
      oldDelegate.thoughtBubble != thoughtBubble;
}
