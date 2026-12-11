import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'package:flutter/scheduler.dart';
import 'pull_refresh.dart';

/// Motion theme (approved 2 Dec 2026): slow motion where there is no reading, stillness where
/// there is. Dots drift a few pixels per second on their own slow paths, as if through a thick
/// liquid. Honours Android's "remove animations" setting, and stops ticking when the app is in the
/// background (Flutter pauses tickers when no frames are drawn).

/// A sparse field of softly twinkling, slowly drifting points.
///
/// `gather` (0 to 1) pulls every dot towards `gatherTo`, used on the sign reveals.
class Starfield extends StatefulWidget {
  const Starfield({
    super.key,
    this.color = Colors.white,
    this.density = 1.0,
    this.seed = 7,
    this.drift = true,
    this.gather,
    this.gatherTo = const Alignment(-0.5, -0.1),
  });
  final Color color;
  final double density; // 1.0 = about 60 stars on a phone screen
  final int seed;
  final bool drift;
  final ValueListenable<double>? gather;
  final Alignment gatherTo;

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<Starfield> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);
  late final List<_Star> _stars = _make();

  List<_Star> _make() {
    final r = Random(widget.seed);
    return List.generate((60 * widget.density).round(), (_) {
      return _Star(
        x: r.nextDouble(),
        y: r.nextDouble(),
        r: 0.6 + r.nextDouble() * 1.4,
        phase: r.nextDouble() * 2 * pi,
        ax: 6 + r.nextDouble() * 10, // drift amplitude in px
        ay: 6 + r.nextDouble() * 10,
        px: 27 + r.nextDouble() * 30, // period in seconds: slow and uneven (about 40% quicker, v0.6.0)
        py: 33 + r.nextDouble() * 36,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => _time.value = elapsed.inMilliseconds / 1000.0)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = lessMotion(context);
    final listenables = <Listenable>[_time, if (widget.gather != null) widget.gather!];
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge(listenables),
          builder: (_, __) => CustomPaint(
            painter: _StarPainter(
              _stars,
              still ? 0 : _time.value,
              widget.color,
              drift: widget.drift && !still,
              gather: widget.gather?.value ?? 0,
              gatherTo: widget.gatherTo,
            ),
          ),
        ),
      ),
    );
  }
}

class _Star {
  final double x, y, r, phase, ax, ay, px, py;
  const _Star({
    required this.x,
    required this.y,
    required this.r,
    required this.phase,
    required this.ax,
    required this.ay,
    required this.px,
    required this.py,
  });
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.stars, this.t, this.color, {required this.drift, required this.gather, required this.gatherTo});
  final List<_Star> stars;
  final double t;
  final Color color;
  final bool drift;
  final double gather;
  final Alignment gatherTo;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final target = gatherTo.alongSize(size);
    final g = Curves.easeInOutCubic.transform(gather.clamp(0.0, 1.0));
    for (var i = 0; i < stars.length; i++) {
      final s = stars[i];
      var p = Offset(s.x * size.width, s.y * size.height);
      if (drift) {
        p += Offset(s.ax * sin(2 * pi * t / s.px + s.phase), s.ay * cos(2 * pi * t / s.py + s.phase));
      }
      if (g > 0) {
        // Each dot settles on a small ring around the target, so they gather without piling up.
        final ring = target + Offset(cos(i * 2.4), sin(i * 2.4)) * (18 + (i % 5) * 7);
        p = Offset.lerp(p, ring, g * 0.85)!;
      }
      final twinkle = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2 * pi / 8 + s.phase));
      paint.color = color.withValues(alpha: (0.10 + 0.30 * twinkle) * (1 + 0.6 * g));
      canvas.drawCircle(p, s.r, paint);
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.t != t || old.gather != gather;
}

/// Loading without a spinner: a few dots drift slowly towards the centre and back out.
class ConvergingDots extends StatefulWidget {
  const ConvergingDots({super.key, this.color = const Color(0xFF7B6FAE)});
  final Color color;

  @override
  State<ConvergingDots> createState() => _ConvergingDotsState();
}

class _ConvergingDotsState extends State<ConvergingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = lessMotion(context);
    return SizedBox.square(
      dimension: 64,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          painter: _ConvergePainter(still ? 0.5 : Curves.easeInOutSine.transform(_c.value), widget.color),
        ),
      ),
    );
  }
}

class _ConvergePainter extends CustomPainter {
  _ConvergePainter(this.v, this.color);
  final double v;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint()..color = color.withValues(alpha: 0.35 + 0.4 * v);
    for (var i = 0; i < 7; i++) {
      final a = i * 2 * pi / 7 + v * 0.6;
      canvas.drawCircle(c + Offset(cos(a), sin(a)) * (24 - 16 * v), 2.4, paint);
    }
  }

  @override
  bool shouldRepaint(_ConvergePainter old) => old.v != v;
}

/// A thin arc across the day with the lavender Bindu dot at "now". It moves with time (checked
/// once a minute), so the day feels alive without anything on the reading moving.
class DayArc extends StatefulWidget {
  const DayArc({super.key, required this.fraction, this.color = const Color(0xFF6F5FA8), this.track, this.pull});
  final double Function() fraction; // 0 at the start of the day, 1 at its end
  final Color color;
  final Color? track;

  /// Pull to refresh (1.0.3): the dot drops straight down from its place on the arc as you pull,
  /// breathes while the check runs, then springs back. It never jumps to the middle.
  final PullState? pull;

  @override
  State<DayArc> createState() => _DayArcState();
}

class _DayArcState extends State<DayArc> with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _back;
  bool _away = false;
  late double _f = widget.fraction();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _toNow());
  }

  @override
  void didUpdateWidget(DayArc old) {
    super.didUpdateWidget(old);
    if (!_away) _f = widget.fraction();
  }

  void _toNow() {
    if (mounted && !_away) setState(() => _f = widget.fraction());
  }

  /// While you are away the dot stays where you last saw it. Back in the app, it waits for the
  /// phone's own opening animation, then glides to now (1.0.0).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _back?.cancel();
    if (state != AppLifecycleState.resumed) {
      _away = true;
    } else if (_away) {
      _back = Timer(SitaraMotion.glideWait, () {
        _away = false;
        _toNow();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _back?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _f.clamp(0.0, 1.0)),
        duration: lessMotion(context) ? Duration.zero : SitaraMotion.glide,
        curve: SitaraMotion.ease,
        builder: (_, f, __) {
          final pull = widget.pull;
          final arc = CustomPaint(painter: _ArcPainter(f, widget.color, widget.track ?? const Color(0xFFE2DBD0)));
          if (pull == null) return arc;
          return ListenableBuilder(
            listenable: Listenable.merge([pull.drop, pull.busy]),
            builder: (context, _) {
              final d = pull.drop.value, busy = pull.busy.value;
              if (d == 0 && !busy) return arc;
              return LayoutBuilder(builder: (context, box) {
                final at = _ArcPainter.at(Size(box.maxWidth, 26), f.clamp(0.0, 1.0));
                return Stack(clipBehavior: Clip.none, children: [
                  CustomPaint(
                      size: Size(box.maxWidth, 26),
                      painter: _ArcPainter(f, widget.color, widget.track ?? const Color(0xFFE2DBD0), dot: false)),
                  Positioned(
                    left: at.dx - 9,
                    top: at.dy - 9 + 26 * d,
                    child: BreathingDot(breathing: busy, color: widget.color),
                  ),
                ]);
              });
            },
          );
        },
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.f, this.color, this.track, {this.dot = true});
  final double f;
  final Color color;
  final Color track;
  final bool dot; // false while pulling: the dot is drawn by DayArc, below its place

  Offset _at(Size s, double t) => at(s, t);

  static Offset at(Size s, double t) {
    // A shallow arc: low at both ends, highest at midday.
    final x = s.width * t;
    final y = s.height - 4 - sin(pi * t) * (s.height - 10);
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(_at(size, 0).dx, _at(size, 0).dy);
    for (var i = 1; i <= 60; i++) {
      final p = _at(size, i / 60);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = track);
    if (!dot) return;
    final c = _at(size, f);
    canvas.drawCircle(c, 7, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawCircle(c, 3.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.f != f || old.dot != dot;
}
