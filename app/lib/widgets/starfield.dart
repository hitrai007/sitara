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

  /// Pull to refresh (1.0.4): the line stretches like a rubber band from the dot's own place
  /// ([DayLine]), snaps back, and the dot breathes in place while the check runs.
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
          final track = widget.track ?? const Color(0xFFE2DBD0);
          final arc = CustomPaint(painter: _ArcPainter(f, widget.color, track));
          if (pull == null) return arc;
          return ListenableBuilder(
            listenable: Listenable.merge([pull.stretch, pull.busy]),
            builder: (context, _) {
              final d = pull.stretch.value, busy = pull.busy.value;
              if (d == 0 && !busy) return arc;
              return LayoutBuilder(builder: (context, box) {
                final size = Size(box.maxWidth, 26);
                final at = DayLine.dot(size, f.clamp(0.0, 1.0), d);
                return Stack(clipBehavior: Clip.none, children: [
                  CustomPaint(size: size, painter: _ArcPainter(f, widget.color, track, dot: false, stretch: d)),
                  Positioned(left: at.dx - 9, top: at.dy - 9, child: BreathingDot(breathing: busy, color: widget.color)),
                ]);
              });
            },
          );
        },
      ),
    );
  }
}

/// The day line's shape, at rest and stretched by a pull (1.0.4). Shared by Home's [DayArc] and the
/// pair view's line, so both stretch the same way.
///
/// At rest it is a shallow arc, low at both ends and highest at midday. A pull of [d] pixels pulls
/// the line down under the dot: both ends stay pinned to the screen edges and leave them at a slight
/// angle, and the line sags in a soft round curve under the dot ("Line B", chosen by Hitesh over a
/// pure soft curve, whose ends looked stiff, and over a straight elastic, which lost the drama;
/// 11 Dec 2026). When the dot sits on or near an end (after 10pm it rests on the right end, from
/// midnight to sunrise on the left), there is no room to stretch, so as the pull starts the stretch
/// point glides in to 18% from the edge and glides back as the line settles.
abstract final class DayLine {
  /// A point on the resting arc, [t] from 0 (sunrise) to 1 (10pm).
  static Offset rest(Size s, double t) => Offset(s.width * t, s.height - 4 - sin(pi * t) * (s.height - 10));

  /// Where the stretch peaks: the dot's place, moved in from a corner while stretched.
  static double peak(double f, double d) {
    final inner = f.clamp(0.18, 0.82);
    return f + (inner - f) * min(1.0, d.abs() / 30);
  }

  /// How much of the stretch reaches [t], 1 at the peak and 0 at both pinned ends.
  static double sag(double t, double peak) {
    final u = t <= peak ? t / max(peak, 0.001) : (1 - t) / max(1 - peak, 0.001);
    return 0.55 * sin(pi / 2 * u) + 0.45 * (1 - cos(pi * u)) / 2;
  }

  /// A point on the line stretched by [d] pixels, for a dot at [f].
  static Offset at(Size s, double t, double f, double d) {
    final p = rest(s, t);
    return d == 0 ? p : Offset(p.dx, p.dy + d * sag(t, peak(f, d)));
  }

  /// Where the dot is drawn while stretched.
  static Offset dot(Size s, double f, double d) => at(s, peak(f, d), f, d);

  /// The whole line as a path.
  static Path path(Size s, double f, double d) {
    const n = 90;
    final first = at(s, 0, f, d);
    final path = Path()..moveTo(first.dx, first.dy);
    for (var i = 1; i <= n; i++) {
      final p = at(s, i / n, f, d);
      path.lineTo(p.dx, p.dy);
    }
    return path;
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.f, this.color, this.track, {this.dot = true, this.stretch = 0});
  final double f;
  final Color color;
  final Color track;
  final bool dot; // false while pulling: the dot is drawn by DayArc, so it can breathe
  final double stretch;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(DayLine.path(size, f, stretch), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = track);
    if (!dot) return;
    final c = DayLine.dot(size, f, stretch);
    canvas.drawCircle(c, 7, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawCircle(c, 3.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.f != f || old.dot != dot || old.stretch != stretch;
}
