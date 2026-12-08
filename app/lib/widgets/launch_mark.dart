import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Carries the phone's launch screen into the app (1.0.0). iPhone (`LaunchScreen.storyboard`) and
/// Android (`launch_background.xml`, `values-v31/styles.xml`) both show the Sitara mark, still, in
/// the middle of paper. This draws the same mark at the same size and spot over the first Flutter
/// frames, then fades out as the first screen fades in.
///
/// It never adds a wait: the first screen calls [ready] as soon as it has something to show. If a new
/// day is still being written after 2 seconds, it hands over to "Writing your day" underneath.
class LaunchMark extends StatefulWidget {
  const LaunchMark({super.key, required this.child});
  final Widget child;

  /// The mark's box on every launch screen, in logical pixels. Change it in all the places named above.
  static const box = 132.0;
  static const longest = Duration(seconds: 2);

  static final _ready = ValueNotifier<bool>(false);

  /// True while the mark still fully covers the screen, so the reading under it needs no fade of its own.
  static bool get covering => _shown && !_ready.value;
  static bool _shown = false;

  static void ready() => _ready.value = true;

  @override
  State<LaunchMark> createState() => _LaunchMarkState();
}

class _LaunchMarkState extends State<LaunchMark> {
  Timer? _timer;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    LaunchMark._ready.value = false;
    LaunchMark._shown = true;
    LaunchMark._ready.addListener(_onReady);
    _timer = Timer(LaunchMark.longest, LaunchMark.ready);
  }

  void _onReady() {
    if (!LaunchMark._ready.value) return;
    _timer?.cancel();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    LaunchMark._ready.removeListener(_onReady);
    LaunchMark._shown = false;
    super.dispose();
  }

  /// Both launch screens centre the mark on the whole display. On Android 14 and earlier Flutter's
  /// view stops above the navigation bar, so its centre sits a little higher: move down by the difference.
  double _nudge(BuildContext context) {
    final view = View.of(context);
    final d = (view.display.size.height - view.physicalSize.height) / view.devicePixelRatio;
    return d > 0 && d < 80 ? d / 2 : 0;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(child: widget.child),
      if (!_gone)
        Positioned.fill(
          child: IgnorePointer(
            ignoring: LaunchMark._ready.value, // no taps on a screen you cannot see yet
            child: ExcludeSemantics(
              child: AnimatedOpacity(
                opacity: LaunchMark._ready.value ? 0 : 1,
                duration: lessMotion(context) ? SitaraMotion.reduced : SitaraMotion.arrive,
                curve: Curves.easeOut,
                onEnd: () => setState(() => _gone = true),
                child: ColoredBox(
                  color: SitaraColors.paper,
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, _nudge(context)),
                      child: const CustomPaint(size: Size.square(LaunchMark.box), painter: _MarkPainter()),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// `design/brand/01-logo/svg/mark.svg`, drawn as a path: an image would still be decoding on the
/// first frame, and the mark would blink.
class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  static const _s =
      'M54.54 67.01Q57.01 67.01 58.33 65.79Q59.65 64.58 59.65 62.73Q59.65 61.51 59.11 60.57Q58.58 59.62'
      ' 57.21 58.82Q55.83 58.01 53.28 57.27Q48.25 55.85 45.40 54.20Q42.55 52.55 41.39 50.37Q40.23 48.19'
      ' 40.23 45.28Q40.23 40.76 43.41 37.83Q46.60 34.90 53.00 34.90Q55.28 34.90 56.78 35.34Q58.27 35.77'
      ' 59.25 36.20Q60.23 36.63 60.90 36.63Q61.41 36.63 61.69 36.20Q61.96 35.77 62.36 35.34Q62.75 34.90'
      ' 63.50 34.90Q64.20 34.90 64.75 35.36Q65.30 35.81 65.70 37.18L67.43 42.37Q67.90 44.02 67.72 45.10'
      'Q67.54 46.18 66.64 46.58Q65.66 46.97 64.70 46.56Q63.73 46.14 62.99 44.97Q61.69 42.69 60.21 41.33'
      'Q58.74 39.97 57.07 39.36Q55.40 38.76 53.51 38.76Q50.49 38.76 49.13 40.07Q47.78 41.39 47.78 43.20'
      'Q47.78 44.49 48.42 45.59Q49.07 46.69 50.72 47.62Q52.37 48.54 55.28 49.33Q59.37 50.35 61.98 51.86'
      'Q64.60 53.38 65.87 55.52Q67.15 57.66 67.15 60.61Q67.15 63.63 65.64 65.95Q64.13 68.27 61.37 69.59'
      'Q58.62 70.90 54.89 70.90Q52.34 70.90 50.86 70.37Q49.39 69.84 48.64 69.33Q47.89 68.82 47.46 68.82'
      'Q46.91 68.82 46.64 69.33Q46.36 69.84 46.05 70.37Q45.73 70.90 44.99 70.90Q44.28 70.90 43.83 70.45'
      'Q43.37 70.00 43.18 68.90L41.84 63.24Q41.45 61.28 41.59 60.29Q41.72 59.31 42.75 59.03Q43.69 58.76'
      ' 44.57 59.23Q45.46 59.70 46.28 61.08Q47.93 64.26 49.92 65.64Q51.90 67.01 54.54 67.01Z';

  static final Path _path = _parse(_s);

  /// Only the absolute commands the mark uses: M, L, Q and Z.
  static Path _parse(String d) {
    final path = Path();
    for (final m in RegExp(r'([MLQZ])([^MLQZ]*)').allMatches(d)) {
      final n = RegExp(r'-?\d+(?:\.\d+)?').allMatches(m.group(2)!).map((x) => double.parse(x.group(0)!)).toList();
      switch (m.group(1)) {
        case 'M':
          path.moveTo(n[0], n[1]);
        case 'L':
          path.lineTo(n[0], n[1]);
        case 'Q':
          path.quadraticBezierTo(n[0], n[1], n[2], n[3]);
        default:
          path.close();
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 108);
    canvas.drawPath(_path, Paint()..color = const Color(0xFF1F1B2E));
    canvas.drawCircle(const Offset(61, 27.5), 4.4, Paint()..color = const Color(0xFF6F5FA8));
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}
