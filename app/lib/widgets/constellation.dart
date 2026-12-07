import 'dart:math';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The sign's constellation, drawn by dots that drift in, settle into the pattern, link up, hold a
/// beat, then soften (v0.6.0, Hitesh 2 Dec 2026). Placed in the open space directly above the sign
/// word so the text stays clean. Patterns are simplified stick figures of the real constellations,
/// in a 0 to 1 box.
class ConstellationShape {
  final List<Offset> stars;
  final List<(int, int)> lines;
  const ConstellationShape(this.stars, this.lines);
}

const constellations = <String, ConstellationShape>{
  'Aries': ConstellationShape([Offset(0.08, 0.62), Offset(0.42, 0.42), Offset(0.68, 0.36), Offset(0.92, 0.5)],
      [(0, 1), (1, 2), (2, 3)]),
  'Taurus': ConstellationShape(
      [Offset(0.06, 0.12), Offset(0.38, 0.48), Offset(0.5, 0.62), Offset(0.62, 0.5), Offset(0.94, 0.1), Offset(0.56, 0.88)],
      [(0, 1), (1, 2), (2, 3), (3, 4), (2, 5)]),
  'Gemini': ConstellationShape(
      [Offset(0.22, 0.06), Offset(0.26, 0.5), Offset(0.3, 0.94), Offset(0.66, 0.08), Offset(0.7, 0.52), Offset(0.76, 0.94)],
      [(0, 1), (1, 2), (3, 4), (4, 5), (0, 3)]),
  'Cancer': ConstellationShape(
      [Offset(0.5, 0.52), Offset(0.5, 0.08), Offset(0.18, 0.92), Offset(0.82, 0.9), Offset(0.5, 0.3)],
      [(1, 4), (4, 0), (0, 2), (0, 3)]),
  'Leo': ConstellationShape([
    Offset(0.12, 0.3), Offset(0.24, 0.1), Offset(0.4, 0.16), Offset(0.42, 0.38), Offset(0.36, 0.6),
    Offset(0.7, 0.55), Offset(0.92, 0.72), Offset(0.74, 0.9),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 4)]),
  'Virgo': ConstellationShape([
    Offset(0.06, 0.28), Offset(0.28, 0.34), Offset(0.46, 0.5), Offset(0.62, 0.44), Offset(0.88, 0.26),
    Offset(0.5, 0.76), Offset(0.74, 0.9),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (2, 5), (5, 6)]),
  'Libra': ConstellationShape(
      [Offset(0.5, 0.08), Offset(0.2, 0.42), Offset(0.8, 0.42), Offset(0.24, 0.9), Offset(0.76, 0.84)],
      [(0, 1), (0, 2), (1, 2), (1, 3), (2, 4)]),
  'Scorpio': ConstellationShape([
    Offset(0.04, 0.18), Offset(0.14, 0.24), Offset(0.24, 0.34), Offset(0.34, 0.5), Offset(0.46, 0.66),
    Offset(0.6, 0.78), Offset(0.76, 0.76), Offset(0.88, 0.62), Offset(0.94, 0.44),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8)]),
  'Sagittarius': ConstellationShape([
    Offset(0.16, 0.5), Offset(0.38, 0.36), Offset(0.56, 0.28), Offset(0.74, 0.42), Offset(0.74, 0.72),
    Offset(0.4, 0.78), Offset(0.18, 0.72),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 0), (1, 5)]),
  'Capricorn': ConstellationShape([
    Offset(0.06, 0.26), Offset(0.3, 0.2), Offset(0.94, 0.16), Offset(0.78, 0.6), Offset(0.5, 0.88), Offset(0.24, 0.6),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0)]),
  'Aquarius': ConstellationShape([
    Offset(0.06, 0.18), Offset(0.28, 0.34), Offset(0.44, 0.22), Offset(0.6, 0.44), Offset(0.5, 0.66),
    Offset(0.72, 0.82), Offset(0.94, 0.7),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6)]),
  'Pisces': ConstellationShape([
    Offset(0.04, 0.14), Offset(0.24, 0.38), Offset(0.48, 0.88), Offset(0.72, 0.52), Offset(0.94, 0.34), Offset(0.86, 0.12),
  ], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5)]),
};

class Constellation extends StatefulWidget {
  const Constellation({super.key, required this.sign, required this.width, this.height = 104,
      this.color = const Color(0xFF6F5FA8)});
  final String sign;
  final double width;
  final double height;
  final Color color;

  @override
  State<Constellation> createState() => _ConstellationState();
}

class _ConstellationState extends State<Constellation> with SingleTickerProviderStateMixin {
  // 0 to 0.33: dots drift in and settle. 0.28 to 0.5: lines draw. 0.5 to 0.8: hold. Then soften.
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  late final List<Offset> _from = _starts();

  List<Offset> _starts() {
    final r = Random(widget.sign.hashCode);
    final n = (constellations[widget.sign]?.stars.length ?? 0);
    return List.generate(n, (_) => Offset(r.nextDouble() * 1.6 - 0.3, r.nextDouble() * 2.2 - 0.6));
  }

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shape = constellations[widget.sign];
    if (shape == null) return SizedBox(height: widget.height);
    if (lessMotion(context)) _c.value = 1;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(painter: _ConstellationPainter(shape, _from, _c.value, widget.color)),
      ),
    );
  }
}

class _ConstellationPainter extends CustomPainter {
  _ConstellationPainter(this.shape, this.from, this.t, this.color);
  final ConstellationShape shape;
  final List<Offset> from;
  final double t;
  final Color color;

  double _seg(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    // Keep the figure's proportions: fit the unit box inside the area, centred.
    final side = min(size.width, size.height * 1.9);
    final box = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side / 1.9);
    Offset place(Offset u) => Offset(box.left + u.dx * box.width, box.top + u.dy * box.height);

    final settle = Curves.easeOutCubic.transform(_seg(0, 0.33));
    final draw = Curves.easeInOutCubic.transform(_seg(0.28, 0.5));
    final soften = Curves.easeInOut.transform(_seg(0.8, 1));
    final pts = [
      for (var i = 0; i < shape.stars.length; i++)
        Offset.lerp(place(from[i]), place(shape.stars[i]), settle)!,
    ];

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.45 * draw * (1 - 0.7 * soften));
    for (final (a, b) in shape.lines) {
      final p = pts[a], q = pts[b];
      canvas.drawLine(p, Offset.lerp(p, q, draw)!, line);
    }
    final dot = Paint()..color = color.withValues(alpha: (0.35 + 0.6 * settle) * (1 - 0.45 * soften));
    final glow = Paint()..color = color.withValues(alpha: 0.12 * settle * (1 - soften));
    for (final p in pts) {
      canvas.drawCircle(p, 6, glow);
      canvas.drawCircle(p, 2.4, dot);
    }
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) => old.t != t;
}
