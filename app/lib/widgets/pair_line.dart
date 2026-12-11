import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'pull_refresh.dart';
import 'starfield.dart' show DayLine;

/// The day line on "You and Riya" (1.0.4, docs/pair-view.md section 4b; mockup
/// https://claude.ai/artifact/A9tDFudBkFb133RBPdXRJh).
///
/// One rule on every screen: the solid Bindu dot means now (Hitesh, 11 Dec 2026). So here it sits at
/// now too, and your hour together is a soft violet glow on the line itself. The first time you open
/// the pair view each day, the bindu gives one soft pulse so the eye lands on now, then two small
/// hollow rings, one for each of you (clay and teal, never pink and blue), glide in from the ends, turn
/// violet as they near each other, meet inside the hour and melt into the glow, which blooms outward
/// from where they met. Rings, not dots: any filled dot reads as a bindu at a glance (Fable review,
/// chosen by Hitesh). When now is inside the hour, the bindu breathes slowly there; once the hour has
/// passed the glow turns a quiet grey violet. Pull to refresh stretches the line exactly like Home's.
class PairLine extends StatefulWidget {
  const PairLine({
    super.key,
    required this.now,
    this.hourFrom,
    this.hourTo,
    this.past = false,
    this.meet = false,
    this.pull,
  });

  /// Where the bindu sits, 0 (sunrise) to 1 (10pm).
  final double now;

  /// The hour together on the same scale, or null for none.
  final double? hourFrom, hourTo;
  final bool past;

  /// Play the meeting (once a day per pair; the screen decides).
  final bool meet;
  final PullState? pull;

  static const clay = Color(0xFFB8776A);
  static const teal = Color(0xFF4F8A99);
  static const violet = Color(0xFF7B6FAE);
  static const quiet = Color(0xFFA9A3BF);

  @override
  State<PairLine> createState() => _PairLineState();
}

class _PairLineState extends State<PairLine> with TickerProviderStateMixin {
  // The meeting's clock in ms (Fable's timing): pulse 0 to 300, rings in from 400, glide to 1300,
  // dissolve to 1550, the glow blooms 1300 to 1800.
  static const _total = 1900.0;
  late final AnimationController _meet = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  late final AnimationController _breath = AnimationController(vsync: this);
  bool _started = false;

  bool get _inside =>
      widget.hourFrom != null && !widget.past && widget.now >= widget.hourFrom! && widget.now <= widget.hourTo!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (widget.meet && widget.hourFrom != null && !reduce) {
        _meet.forward();
      } else {
        _meet.value = 1;
      }
    }
    _syncBreath();
  }

  @override
  void didUpdateWidget(PairLine old) {
    super.didUpdateWidget(old);
    _syncBreath();
  }

  void _syncBreath() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final busy = widget.pull?.busy.value ?? false;
    if ((_inside || busy) && !reduce) {
      // Slow inside your hour (about 4s a breath), quicker while a refresh check runs.
      final d = Duration(milliseconds: busy ? 900 : 2000);
      if (!_breath.isAnimating || _breath.duration != d) {
        _breath.duration = d;
        _breath.repeat(reverse: true);
      }
    } else {
      _breath.stop();
      _breath.value = 0;
    }
  }

  @override
  void dispose() {
    _meet.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pull = widget.pull;
    final listen = <Listenable>[_meet, _breath, if (pull != null) pull.stretch, if (pull != null) pull.busy];
    return SizedBox(
      height: 26,
      width: double.infinity,
      child: ListenableBuilder(
        listenable: Listenable.merge(listen),
        builder: (context, _) {
          if (pull != null && pull.busy.value != _breath.isAnimating && !_inside) _syncBreath();
          return CustomPaint(
            painter: _PairPainter(
              now: widget.now.clamp(0.0, 1.0),
              from: widget.hourFrom,
              to: widget.hourTo,
              past: widget.past,
              t: _meet.value * _total,
              breath: Curves.easeInOut.transform(_breath.value),
              stretch: pull?.stretch.value ?? 0,
            ),
          );
        },
      ),
    );
  }
}

class _PairPainter extends CustomPainter {
  _PairPainter({required this.now, this.from, this.to, required this.past, required this.t, required this.breath, required this.stretch});
  final double now;
  final double? from, to;
  final bool past;
  final double t; // ms into the meeting; 1900 when done
  final double breath; // 0 to 1
  final double stretch;

  static double _cl(double x, double a, double b) => ((x - a) / (b - a)).clamp(0.0, 1.0);
  static double _io(double x) => x < .5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(double x) => DayLine.at(size, x, now, stretch);
    canvas.drawPath(DayLine.path(size, now, stretch), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFE2DBD0));

    if (from != null && to != null) {
      final mid = (from! + to!) / 2, half = (to! - from!) / 2;
      // The glow: a flat, wide, low-alpha stroke with soft ends (no blur), blooming from the middle.
      final g = _io(_cl(t, 1300, 1800));
      if (g > 0) {
        final a = mid - half * g, b = mid + half * g;
        final path = Path();
        for (var i = 0; i <= 16; i++) {
          final p = at(a + (b - a) * i / 16);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 7
          ..color = (past ? PairLine.quiet : PairLine.violet).withValues(alpha: (past ? 0.28 : 0.32) * min(1.0, g * 1.4)));
      }
      // The rings: in at the ends, glide, turn violet over the last 30% of the way, then dissolve.
      if (t >= 400 && t <= 1550) {
        final p = _io(_cl(t, 400, 1300));
        final op = _cl(t, 400, 550) * (1 - _cl(t, 1300, 1550));
        final v = _cl(p, .7, 1);
        for (final (x, c) in [(0.01 + (mid - 0.01) * p, PairLine.clay), (0.99 - (0.99 - mid) * p, PairLine.teal)]) {
          final o = at(x);
          canvas.drawCircle(o, 4.5, Paint()..color = SitaraColors.paper.withValues(alpha: op));
          canvas.drawCircle(o, 4.5, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = Color.lerp(c, PairLine.violet, v)!.withValues(alpha: op));
        }
      }
    }

    // The bindu, last, so a ring passes behind it. One soft pulse at the start of the meeting.
    final c = DayLine.dot(size, now, stretch);
    final pulse = t < 300 ? sin(pi * t / 300) : 0.0;
    final halo = 1 + 0.5 * max(pulse, breath);
    canvas.drawCircle(c, 7 * halo, Paint()..color = PairLine.violet.withValues(alpha: 0.12));
    canvas.drawCircle(c, 3.6, Paint()..color = const Color(0xFF6F5FA8));
  }

  @override
  bool shouldRepaint(_PairPainter old) =>
      old.t != t || old.breath != breath || old.stretch != stretch || old.now != now || old.past != past || old.from != from;
}
