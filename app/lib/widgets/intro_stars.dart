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
  const IntroStars({super.key, required this.target, required this.color, this.count = 16, this.seed = 11, this.hurry = false});
  final GlobalKey target;
  final Color color;
  final int count;
  final int seed;

  /// Someone tapped to skip: the same movement, six times quicker, so nothing jumps.
  final bool hurry;

  /// Twinkling, then gathering, in seconds.
  static const twinkleFor = 1.3;
  static const gatherFor = 1.7;

  /// When the stars meet: the Bindu forms here, and the headline under it starts to rise.
  static const meetAt = Duration(milliseconds: 2900);

  @override
  State<IntroStars> createState() => _IntroStarsState();
}

class _IntroStarsState extends State<IntroStars> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _t = ValueNotifier<double>(0);
  Duration _last = Duration.zero;
  late final List<_S> _stars = _make();

  List<_S> _make() {
    final r = Random(widget.seed);
    return List.generate(widget.count, (i) {
      return _S(
        x: 0.08 + r.nextDouble() * 0.84,
        y: 0.14 + r.nextDouble() * 0.36, // the words are not there yet, so the sky can be wide
        r: 1.9 + r.nextDouble() * 1.3,
        start: 0.08 + (i / widget.count) * 0.5 + r.nextDouble() * 0.15, // first ones within ~0.2s
        period: 2.2 + r.nextDouble() * 1.6,
        lag: r.nextDouble() * 0.5, // each star leaves at its own moment, but they all arrive together
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) {
      final dt = (e - _last).inMicroseconds / 1e6;
      _last = e;
      final rush = widget.hurry && _t.value < IntroStars.twinkleFor + IntroStars.gatherFor;
      _t.value += dt * (rush ? 6 : 1);
    })..start();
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

    // The Bindu is made of the stars that have reached it: nothing shows there before they meet
    // (Hitesh, 16 Dec 2026: it used to fade in while they were still on their way).
    var met = 0.0;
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
        final g = Curves.easeInOutCubic.transform(((t - tw - s.lag) / (ga - s.lag)).clamp(0.0, 1.0));
        if (g > 0) {
          // A gentle curve in, not a straight line, so it feels drawn rather than sucked.
          final mid = Offset.lerp(home, tg, 0.5)! + const Offset(0, -24);
          p = Offset.lerp(Offset.lerp(home, mid, g)!, Offset.lerp(mid, tg, g)!, g)!;
          final joined = Curves.easeInOut.transform(((g - 0.95) / 0.05).clamp(0.0, 1.0));
          met += joined / stars.length;
          // Stays lit all the way in, then becomes part of the Bindu.
          a = (a + (1 - a) * (g * 2).clamp(0.0, 1.0)) * (1 - joined);
        }
      }
      if (a <= 0.01) continue;
      glow.color = color.withValues(alpha: 0.22 * a);
      canvas.drawCircle(p, r * 2.6, glow);
      dot.color = color.withValues(alpha: 0.75 * a);
      canvas.drawCircle(p, r, dot);
    }

    // The Bindu: grows as each star joins it, then breathes slowly.
    if (tg != null && met > 0) {
      final settle = t - tw - ga;
      final breath = settle > 0 ? 0.5 + 0.5 * cos(2 * pi * settle / 4.5) : 1.0;
      glow.color = color.withValues(alpha: (0.10 + 0.08 * breath) * met);
      canvas.drawCircle(tg, 11 + 3 * breath, glow);
      dot.color = color;
      canvas.drawCircle(tg, 5 * sqrt(met), dot);
    }
  }

  @override
  bool shouldRepaint(_P old) => old.t != t || old.target != target;
}
