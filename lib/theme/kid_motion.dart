import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

bool _runningUnderFlutterTest() {
  if (kIsWeb) return false;
  try {
    return Platform.environment['FLUTTER_TEST'] == 'true';
  } catch (_) {
    return false;
  }
}

/// Master switch for the always-on movement (floating, swaying, waves). It is off while widget tests run, because
/// an animation that never ends would stop `pumpAndSettle` from returning. It is also off when the phone's
/// "remove animations" setting is on, see [ambientMotionOn].
bool kAmbientMotion = !_runningUnderFlutterTest();

bool ambientMotionOn(BuildContext context) => kAmbientMotion && !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);

/// A tap that gives a tiny buzz. Use it for answer buttons.
void kidTapFeedback() {
  HapticFeedback.selectionClick();
}

/// How a picture or emoji moves on its own.
enum AliveKind {
  /// Drifts up and down, like something in space or under water.
  float,

  /// Tilts from side to side around its bottom, like a lion's mane, a leaf or a tail.
  sway,

  /// Fades and grows a little, like a star twinkling.
  twinkle,

  /// Slides side to side with a small bob, like something on a wave.
  wave,

  /// Slowly grows and shrinks, like breathing.
  pulse,

  /// Hops now and then.
  bounce,
}

/// Which movement suits each theme. [index] lets neighbours in a scatter move differently.
AliveKind aliveKindFor(String themeId, {int index = 0}) {
  switch (themeId) {
    case 'space':
      return index.isEven ? AliveKind.twinkle : AliveKind.float;
    case 'jungle':
      return AliveKind.sway;
    case 'candy':
      return index.isEven ? AliveKind.pulse : AliveKind.bounce;
    case 'ocean':
      return index.isEven ? AliveKind.wave : AliveKind.float;
    case 'dinosaur':
      return index.isEven ? AliveKind.sway : AliveKind.pulse;
    case 'farm':
      return index.isEven ? AliveKind.bounce : AliveKind.sway;
  }
  return AliveKind.float;
}

/// Keeps [child] gently moving. The picture itself is never changed: it only moves, turns, grows or fades.
class Alive extends StatefulWidget {
  const Alive({
    super.key,
    required this.child,
    this.kind = AliveKind.float,
    this.phase = 0,
    this.period = const Duration(milliseconds: 3600),
    this.amount = 1,
  });

  final Widget child;
  final AliveKind kind;

  /// 0 to 1: where in the cycle to start, so several widgets do not move in step.
  final double phase;
  final Duration period;

  /// 1 is the normal size of the movement; use less for small things and more for big ones.
  final double amount;

  @override
  State<Alive> createState() => _AliveState();
}

class _AliveState extends State<Alive> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ambientMotionOn(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ambientMotionOn(context)) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (BuildContext context, Widget? child) {
          final double t = (_c.value + widget.phase) % 1.0;
          final double s = math.sin(2 * math.pi * t);
          final double a = widget.amount;
          switch (widget.kind) {
            case AliveKind.float:
              return Transform.translate(offset: Offset(0, -6 * s * a), child: child);
            case AliveKind.sway:
              return Transform.rotate(angle: 0.12 * s * a, alignment: Alignment.bottomCenter, child: child);
            case AliveKind.twinkle:
              final double k = 0.5 + 0.5 * s;
              return Opacity(
                opacity: 0.55 + 0.45 * k,
                child: Transform.scale(scale: 0.9 + 0.2 * k * a, child: child),
              );
            case AliveKind.wave:
              return Transform.translate(
                offset: Offset(8 * s * a, 3 * math.cos(4 * math.pi * t) * a),
                child: Transform.rotate(angle: 0.06 * s * a, child: child),
              );
            case AliveKind.pulse:
              return Transform.scale(scale: 1 + 0.08 * (0.5 + 0.5 * s) * a, child: child);
            case AliveKind.bounce:
              return Transform.translate(offset: Offset(0, -10 * math.sin(math.pi * t) * a), child: child);
          }
        },
      ),
    );
  }
}

/// Makes an answer shrink a little while a finger is on it and pop when it becomes selected.
class SelectPop extends StatefulWidget {
  const SelectPop({super.key, required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  State<SelectPop> createState() => _SelectPopState();
}

class _SelectPopState extends State<SelectPop> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  bool _down = false;

  @override
  void didUpdateWidget(SelectPop old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _pop.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _press(true),
      onPointerUp: (_) => _press(false),
      onPointerCancel: (_) => _press(false),
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 90),
        child: AnimatedBuilder(
          animation: _pop,
          child: widget.child,
          builder: (BuildContext context, Widget? child) {
            final double grow = 0.08 * math.sin(math.pi * Curves.easeOut.transform(_pop.value));
            return Transform.scale(scale: 1 + grow, child: child);
          },
        ),
      ),
    );
  }
}

/// Two soft waves that drift sideways along the bottom of a screen.
class WaveBand extends StatefulWidget {
  const WaveBand({super.key, required this.color, this.height = 96});

  final Color color;
  final double height;

  @override
  State<WaveBand> createState() => _WaveBandState();
}

class _WaveBandState extends State<WaveBand> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ambientMotionOn(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: widget.height,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(painter: _WavePainter(_c, widget.color)),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (int layer = 0; layer < 2; layer++) {
      final double phase = animation.value * 2 * math.pi * (layer == 0 ? 1 : -1) + layer * 1.7;
      final double base = size.height * (0.45 + 0.2 * layer);
      final double amp = size.height * (0.1 - 0.02 * layer);
      final Path path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 6) {
        path.lineTo(x, base + amp * math.sin(x / size.width * 2 * math.pi * 1.5 + phase));
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: layer == 0 ? 0.24 : 0.16));
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.color != color;
}

/// Movement for the theme mascot, picked from its emoji (a [KidPalette] only carries the emoji).
AliveKind aliveKindForMascot(String mascot) {
  switch (mascot) {
    case '🚀':
      return AliveKind.float;
    case '🦁':
    case '🦕':
    case '🐮':
      return AliveKind.sway;
    case '🦄':
      return AliveKind.bounce;
    case '🐠':
      return AliveKind.wave;
  }
  return AliveKind.pulse;
}

/// Pops a message in once. A wrong answer also gives a short shake.
class FeedbackPop extends StatefulWidget {
  const FeedbackPop({super.key, required this.child, this.wrong = false});

  final Widget child;
  final bool wrong;

  @override
  State<FeedbackPop> createState() => _FeedbackPopState();
}

class _FeedbackPopState extends State<FeedbackPop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final double t = _c.value;
        final double shake = widget.wrong ? 8 * math.sin(4 * math.pi * t) * (1 - t) : 0;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: Transform.scale(scale: 0.9 + 0.1 * Curves.easeOutBack.transform(t), child: child),
        );
      },
    );
  }
}

/// Fades a new step in and lifts it a little. Runs once when the step appears.
class StepEntrance extends StatelessWidget {
  const StepEntrance({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (BuildContext context, double t, Widget? child) {
        return Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child));
      },
    );
  }
}
