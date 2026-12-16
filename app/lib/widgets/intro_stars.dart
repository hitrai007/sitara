import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'package:flutter/scheduler.dart';

/// The intro's opening (next build, approved by Hitesh 3 Dec 2026, after Richa said the old drift
/// looked like dirt on the screen). A few soft stars twinkle in at staggered times, so they read as
/// stars within the first second, then glide together into one lavender point: the Bindu, which
/// then breathes slowly above the headline. Follows the motion theme (D60): slow, and dots gather.
///
/// `target` is the widget the stars gather on; its centre becomes the Bindu. With Android's
/// "remove animations" on, only the still Bindu is drawn.
class IntroStars extends StatefulWidget {
  const IntroStars({super.key, required this.target, required this.color, this.count = 16, this.seed = 11});
  final GlobalKey target;
  final Color color;
  final int count;
  final int seed;

  /// Twinkling, then gathering, in seconds.
  /// Shorter since 1.0.5 (31) (2.6 and 2.4 before), because the words now wait for the Bindu.
  static const twinkleFor = 1.6;
  static const gatherFor = 1.6;

  /// When the words under the Bindu start to rise: as it forms, so both settle together.
  static const wordsAt = Duration(milliseconds: 2100);

  @override
  State<IntroStars> createState() => _IntroStarsState();
}

class _IntroStarsState extends State<IntroStars> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _t = ValueNotifier<double>(0);
  late final List<_S> _stars = _make();

  List<_S> _make() {
    final r = Random(widget.seed);
    return List.generate(widget.count, (i) {
      return _S(
        x: 0.08 + r.nextDouble() * 0.84,
        y: 0.07 + r.nextDouble() * 0.26, // above the headline, never over words
        r: 1.9 + r.nextDouble() * 1.3,
        start: 0.08 + (i / widget.count) * 0.6 + r.nextDouble() * 0.15, // first ones within ~0.2s
        period: 2.2 + r.nextDouble() * 1.6,
        lag: r.nextDouble() * 0.5, // each star leaves for the Bindu at its own moment
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => _t.value = e.inMilliseconds / 1000.0)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  Offset? _targetIn(BuildContext context) {
    final me = context.findRenderObject() as RenderBox?;
    final tb = widget.target.currentContext?.findRenderObject() as RenderBox?;
    if (me == null || tb == null || !me.hasSize || !tb.hasSize) return null;
    return me.globalToLocal(tb.localToGlobal(tb.size.centerLeft(Offset(5, 0))));
  }

  @override
  Widget build(BuildContext context) {
    final still = lessMotion(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _t,
          builder: (context, _) {
            if (still && _ticker.isActive) _ticker.stop();
            return CustomPaint(
              painter: _P(_stars, still ? 1000 : _t.value, widget.color, _targetIn(context)),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _S {
  final double x, y, r, start, period, lag;
  const _S({required this.x, required this.y, required this.r, required this.start, required this.period, required this.lag});
}

class _P extends CustomPainter {
  _P(this.stars, this.t, this.color, this.target);
  final List<_S> stars;
  final double t;
  final Color color;
  final Offset? target;

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final dot = Paint();
    final tg = target;
    const tw = IntroStars.twinkleFor;
    const ga = IntroStars.gatherFor;

    for (final s in stars) {
      final home = Offset(s.x * size.width, s.y * size.height);
      // Twinkle: fade in from nothing, then breathe between faint and bright on its own period.
      final since = t - s.start;
      if (since <= 0) continue;
      final appear = Curves.easeOut.transform((since / 0.7).clamp(0.0, 1.0));
      final breathe = 0.55 + 0.45 * cos(2 * pi * since / s.period);
      var a = appear * breathe;
      var p = home;
      var r = s.r;
      if (tg != null) {
        final g = Curves.easeInOutCubic.transform(((t - tw - s.lag) / (ga - 0.5)).clamp(0.0, 1.0));
        if (g > 0) {
          // A gentle curve in, not a straight line, so it feels drawn rather than sucked.
          final mid = Offset.lerp(home, tg, 0.5)! + Offset(0, -24);
          p = Offset.lerp(Offset.lerp(home, mid, g)!, Offset.lerp(mid, tg, g)!, g)!;
          a = a * (1 - g) + 0.9 * g * (1 - g) * 2;
          r = s.r * (1 - 0.4 * g);
        }
        if (g >= 1) continue;
      }
      if (a <= 0.01) continue;
      glow.color = color.withValues(alpha: 0.22 * a);
      canvas.drawCircle(p, r * 2.6, glow);
      dot.color = color.withValues(alpha: 0.75 * a);
      canvas.drawCircle(p, r, dot);
    }

    // The Bindu: appears as the stars arrive, then breathes slowly.
    if (tg != null) {
      final b = Curves.easeOut.transform(((t - tw - 0.5) / (ga - 0.5)).clamp(0.0, 1.0));
      if (b > 0) {
        final settle = t - tw - ga;
        final breath = settle > 0 ? 0.5 + 0.5 * cos(2 * pi * settle / 4.5) : 1.0;
        glow.color = color.withValues(alpha: (0.10 + 0.08 * breath) * b);
        canvas.drawCircle(tg, 11 + 3 * breath, glow);
        dot.color = color.withValues(alpha: b);
        canvas.drawCircle(tg, 5 * b, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_P old) => old.t != t || old.target != target;
}
