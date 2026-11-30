import 'dart:math';

import 'package:flutter/material.dart';

/// A sparse field of softly twinkling points. Decorative only, kept very quiet (D14).
class Starfield extends StatefulWidget {
  const Starfield({super.key, this.color = Colors.white, this.density = 1.0, this.seed = 7});
  final Color color;
  final double density; // 1.0 = about 60 stars on a phone screen
  final int seed;

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<Starfield> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 8))
    ..repeat();
  late final List<_Star> _stars = _make();

  List<_Star> _make() {
    final r = Random(widget.seed);
    return List.generate((60 * widget.density).round(), (_) {
      return _Star(r.nextDouble(), r.nextDouble(), 0.6 + r.nextDouble() * 1.4, r.nextDouble() * 2 * pi);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(painter: _StarPainter(_stars, _c.value, widget.color)),
        ),
      ),
    );
  }
}

class _Star {
  final double x, y, r, phase;
  const _Star(this.x, this.y, this.r, this.phase);
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.stars, this.t, this.color);
  final List<_Star> stars;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final s in stars) {
      final twinkle = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2 * pi + s.phase));
      paint.color = color.withValues(alpha: 0.10 + 0.30 * twinkle);
      canvas.drawCircle(Offset(s.x * size.width, s.y * size.height), s.r, paint);
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.t != t;
}
