import 'dart:math';
import '../../services/analytics.dart';
import '../../services/local_store.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/zodiac.dart';
import '../../data/repository.dart';
import '../../state/profile.dart';
import '../../widgets/starfield.dart';
import '../home/home_screen.dart';

/// The reveal while the first reading is "processed" (D29, D42).
/// About 5 seconds: an orbit that starts slow and speeds up, collapses into one star, then a done
/// state. Meanwhile, hand-written trait lines for the Sun sign, Moon sign and the pair fade in.
class RevealScreen extends StatefulWidget {
  const RevealScreen({super.key});

  @override
  State<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends State<RevealScreen> with SingleTickerProviderStateMixin {
  static const total = Duration(milliseconds: 5400);
  late final AnimationController _c = AnimationController(vsync: this, duration: total);
  TraitBank? _traits;
  bool _doneHaptic = false;

  @override
  void initState() {
    super.initState();
    final p = ProfileScope.read(context);
    p.repo.traits().then((t) {
      if (mounted) setState(() => _traits = t);
    });
    // Warm the first reading so home opens instantly.
    if (p.personaId != null && p.mockDate != null) {
      p.repo.reading(p.personaId!, p.mockDate!);
      p.repo.dailyContext(p.personaId!, p.mockDate!);
    }
    _c.addListener(_tick);
    _c.forward().whenComplete(_toHome);
  }

  void _tick() {
    if (!_doneHaptic && _c.value > 0.70) {
      _doneHaptic = true;
      HapticFeedback.mediumImpact();
    }
  }

  void _toHome() {
    if (!mounted) return;
    ProfileScope.read(context).update((p) => p.onboarded = true);
    LocalStore.instance.startFirstVisit(); // visits count from here, never during setup (build 25)
    Analytics.log('onboard_step', {'step': 'home'});
    Navigator.of(context).pushReplacement(calmRoute(const HomeScreen(firstReading: true)));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final sun = tropicalSunSign(p.dob ?? DateTime(1995));
    final moon = p.moonSign ?? '';
    final t = _traits;
    final sunT = t?.sun[sun];
    final moonT = t?.moon[moon];
    final pair = t?.pair['${signElement[sun]}_${signElement[moon]}'];

    final lines = <(double, String, TextStyle)>[
      (
        0.06,
        'Your Sun sign is $sun${sunT != null ? ', ${sunT.nickname}' : ''}.',
        SitaraType.display(22, color: SitaraColors.paper)
      ),
      (
        0.24,
        'But your Moon sign is $moon${moonT != null ? ', ${moonT.nickname}' : ''}.',
        SitaraType.display(22, color: SitaraColors.paper)
      ),
      if (moonT != null) (0.34, moonT.line, SitaraType.body(16, color: SitaraColors.paper.withValues(alpha: 0.75))),
      if (pair != null) (0.50, pair, SitaraType.body(16, color: SitaraColors.paper.withValues(alpha: 0.75))),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: SitaraColors.night,
      ),
      child: Scaffold(
        backgroundColor: SitaraColors.night,
        body: Stack(
          children: [
            const Positioned.fill(child: Starfield(color: Colors.white, density: 0.8, seed: 11)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final v = _c.value;
                    // Centred, and scaled down as a whole only when it cannot fit (very small screens or
                    // very large text); on every current phone it shows at full size (v0.9.7, checked by
                    // test/reveal_layout_test.dart on iPhone SE, 17, 17 Pro Max and Galaxy S24 Ultra).
                    return LayoutBuilder(
                        builder: (context, box) => Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: box.maxWidth,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Center(
                                        child: SizedBox.square(
                                          dimension: 200,
                                          child: CustomPaint(painter: _OrbitPainter(v)),
                                        ),
                                      ),
                                      const SizedBox(height: 48),
                                      // At least 230 tall, and taller when long Sun and Moon names wrap (overflow fix,
                                      // v0.9.3: the words ran 30 points past a fixed 230 box on a Pixel-size phone).
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(minHeight: 230),
                                        child: Stack(
                                          children: [
                                            // Trait lines, fading in one by one, fading out at the end.
                                            Opacity(
                                              opacity: _fade(v, 0.0, 0.04, 0.70, 0.76),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  for (final (at, text, style) in lines)
                                                    Padding(
                                                      padding: const EdgeInsets.only(bottom: 14),
                                                      child: Opacity(
                                                        opacity: _fade(v, at, at + 0.06, 2, 2),
                                                        child: Transform.translate(
                                                          offset: Offset(0, 8 * (1 - _fade(v, at, at + 0.06, 2, 2))),
                                                          child: Text(text, style: style),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            // Done state.
                                            Align(
                                              alignment: Alignment.topCenter,
                                              child: Opacity(
                                                opacity: _fade(v, 0.78, 0.86, 2, 2),
                                                child: Column(
                                                  children: [
                                                    Text('Your day is ready${p.name.isNotEmpty ? ', ${p.name}' : ''}.',
                                                        textAlign: TextAlign.center,
                                                        style: SitaraType.display(26, color: SitaraColors.paper)),
                                                    const SizedBox(height: 10),
                                                    Text('Written for you, from the sky you were born under.',
                                                        textAlign: TextAlign.center,
                                                        style: SitaraType.body(14,
                                                            color: SitaraColors.paper.withValues(alpha: 0.6))),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ));
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 0 before [a], ramps to 1 by [b], holds, ramps down from [c] to 0 at [d].
  static double _fade(double v, double a, double b, double c, double d) {
    if (v <= a) return 0;
    if (v < b) return Curves.easeOut.transform((v - a) / (b - a));
    if (v <= c) return 1;
    if (v < d) return 1 - Curves.easeIn.transform((v - c) / (d - c));
    return 0;
  }
}

/// Twelve points orbit slowly, accelerate, then collapse into one gold star with a check.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width * 0.42;

    // Phase 1 (0 to 0.66): accelerating orbit. Phase 2 (0.66 to 0.76): collapse. Phase 3: star and check.
    final orbitT = (v / 0.66).clamp(0.0, 1.0);
    final collapseT = ((v - 0.66) / 0.10).clamp(0.0, 1.0);
    final starT = ((v - 0.72) / 0.12).clamp(0.0, 1.0);
    final checkT = ((v - 0.80) / 0.10).clamp(0.0, 1.0);

    final angle = 2 * pi * 3.2 * Curves.easeInCubic.transform(orbitT) + 2 * pi * 0.6 * collapseT;
    final r = maxR * (1 - Curves.easeInBack.transform(collapseT).clamp(0.0, 1.0));

    // Faint guide ring.
    canvas.drawCircle(
      c,
      maxR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.08 * (1 - collapseT)),
    );

    // Orbiting points with short trails that lengthen as speed grows.
    final speed = Curves.easeInCubic.transform(orbitT);
    for (var i = 0; i < 12; i++) {
      final base = angle + i * 2 * pi / 12;
      for (var k = 0; k < 6; k++) {
        final a = base - k * 0.05 * speed;
        final p = c + Offset(cos(a), sin(a)) * r;
        final alpha = (0.85 - k * 0.15).clamp(0.0, 1.0) * (0.35 + 0.65 * orbitT) * (1 - starT);
        canvas.drawCircle(
          p,
          k == 0 ? 2.6 : 1.8,
          Paint()..color = (i.isEven ? SitaraColors.gold : Colors.white).withValues(alpha: alpha),
        );
      }
    }

    // The star.
    if (starT > 0) {
      final glow = Paint()
        ..color = SitaraColors.gold.withValues(alpha: 0.25 * starT)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24);
      canvas.drawCircle(c, 46 * Curves.easeOutBack.transform(starT), glow);
      canvas.drawCircle(
          c, 30 * Curves.easeOutBack.transform(starT), Paint()..color = SitaraColors.gold.withValues(alpha: starT));
    }

    // The check, drawn as a stroke.
    if (checkT > 0) {
      final path = Path()
        ..moveTo(c.dx - 11, c.dy + 1)
        ..lineTo(c.dx - 3, c.dy + 9)
        ..lineTo(c.dx + 12, c.dy - 8);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * Curves.easeOut.transform(checkT)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = SitaraColors.night,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.v != v;
}
