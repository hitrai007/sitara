import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Pull to refresh, Sitara's way (1.0.4, docs/pair-view.md section 4; mockup
/// https://claude.ai/artifact/A9tDFudBkFb133RBPdXRJh). No Material spinner and no sliding page.
///
/// The day switch at the top stays still. Pulling down at the top stretches the day line like a rubber
/// band pinned at both screen edges, deepest under the Bindu dot, and the reading below rides down
/// with the dot. Let go and the line snaps straight back with one small overshoot, never pausing on
/// the way (Hitesh, 11 Dec 2026). If it was pulled past the arming point, the dot then breathes in its
/// own place on the line while the check runs, and one calm line shows for a few seconds
/// (core/refresh_lines.dart). A quick fling back to the top gives the line the same springy stretch.
///
/// How: the scroll view uses [TopBandPhysics], so the content never moves past the top (iOS still
/// bounces at the bottom). Pulls and flings past the top arrive as overscroll; this widget turns them
/// into [PullState.stretch], in pixels, which the arc paints and the content below uses as padding.
class PullState {
  /// How far the line is stretched under the dot, in logical pixels. 0 at rest; a little below 0
  /// during the overshoot as it snaps back (the line lifts slightly above its rest).
  final stretch = ValueNotifier<double>(0);

  /// The check is running.
  final busy = ValueNotifier<bool>(false);

  /// The line to show, or null. Clears itself after a few seconds.
  final line = ValueNotifier<String?>(null);
  Timer? _clear;

  /// Shows [text] for 5 to 6 seconds, longer lines a little longer.
  void say(String? text) {
    _clear?.cancel();
    line.value = text;
    if (text == null) return;
    _clear = Timer(Duration(milliseconds: 4500 + (text.length * 25).clamp(0, 1500)), () => line.value = null);
  }

  void dispose() {
    _clear?.cancel();
    stretch.dispose();
    busy.dispose();
    line.dispose();
  }
}

/// Bouncing scroll physics that never goes past the top: the top is where the rubber band takes over.
/// At the bottom it still bounces on iOS-style screens.
class TopBandPhysics extends BouncingScrollPhysics {
  const TopBandPhysics({super.parent});

  @override
  TopBandPhysics applyTo(ScrollPhysics? ancestor) => TopBandPhysics(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (value < position.pixels && position.pixels <= position.minScrollExtent) return value - position.pixels;
    if (value < position.minScrollExtent && position.minScrollExtent < position.pixels) {
      return value - position.minScrollExtent;
    }
    return 0;
  }
}

/// The rubber: the further you pull, the harder it gets. [raw] is finger travel past the top.
double bandStretch(double raw) => PullToRefresh.maxStretch * (1 - exp(-raw / 150));

class PullToRefresh extends StatefulWidget {
  const PullToRefresh({super.key, required this.state, required this.onRefresh, required this.child});
  final PullState state;

  /// Does the real check and returns the line to show.
  final Future<String?> Function() onRefresh;
  final Widget child;

  /// The deepest the line goes, and where a release starts a refresh (about 100px of finger travel).
  static const maxStretch = 96.0;
  static const armAt = 48.0;

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh> with SingleTickerProviderStateMixin {
  // Underdamped (ratio about 0.53): it snaps back with one small overshoot, as in the mockup.
  static const _spring = SpringDescription(mass: 1, stiffness: 260, damping: 17);
  late final AnimationController _c = AnimationController.unbounded(vsync: this)
    ..addListener(() => widget.state.stretch.value = _c.value);
  double _raw = 0;
  bool _pulling = false;
  bool _ticked = false;

  bool get _reduce => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final s = widget.state;
    if (s.busy.value) return;
    s.busy.value = true;
    String? text;
    try {
      // At least 600ms, so the dot is seen to breathe and the line never flashes.
      final r = await Future.wait([widget.onRefresh(), Future<void>.delayed(const Duration(milliseconds: 600))]);
      text = r.first as String?;
    } catch (_) {
      text = null;
    }
    if (!mounted) return;
    s.busy.value = false;
    s.say(text);
    if (text != null) SemanticsService.sendAnnouncement(View.of(context), text, Directionality.of(context));
  }

  void _set(double raw) {
    _raw = max(0, raw);
    final d = bandStretch(_raw);
    widget.state.stretch.value = _reduce ? 0 : d;
    final armed = d >= PullToRefresh.armAt;
    if (armed && !_ticked && !widget.state.busy.value) HapticFeedback.lightImpact(); // one tick
    _ticked = armed;
  }

  /// Snaps back from wherever it is, with [velocity] in pixels a second (down is positive).
  void _snapBack({double velocity = 0}) {
    if (_reduce) {
      _c.stop();
      widget.state.stretch.value = 0;
      return;
    }
    _c.value = widget.state.stretch.value;
    _c.animateWith(SpringSimulation(_spring, _c.value, 0, velocity));
  }

  void _release() {
    final armed = bandStretch(_raw) >= PullToRefresh.armAt;
    _pulling = false;
    _raw = 0;
    _ticked = false;
    _snapBack(); // straight back, no hold (Hitesh, 11 Dec 2026)
    if (armed) unawaited(_run());
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _c.stop();
      _pulling = true;
      _raw = 0;
    } else if (n is OverscrollNotification && n.overscroll < 0) {
      if (n.dragDetails != null) {
        // Pulling down at the top.
        _c.stop();
        _pulling = true;
        _set(_raw - n.overscroll);
      } else if (!_pulling && n.velocity < 0) {
        // A fling hit the top: the line takes the bump and springs back (1.0.4, item 2).
        _snapBack(velocity: (-n.velocity * 0.12).clamp(0.0, 900.0));
      }
    } else if (n is ScrollUpdateNotification && n.dragDetails != null && _raw > 0 && (n.scrollDelta ?? 0) > 0) {
      // Pushing back up mid-pull: the band gives back first.
      _set(_raw - n.scrollDelta!);
    } else if (n is ScrollEndNotification && _pulling) {
      _release();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Screen readers cannot pull, so they get a Refresh action on the whole screen.
    return Semantics(
      customSemanticsActions: {const CustomSemanticsAction(label: 'Refresh'): () => unawaited(_run())},
      child: NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
    );
  }
}

/// Space that grows as the line stretches, so whatever sits below the line rides down with the dot.
/// A sliver for Home's scroll view; [PullFollow.box] for a plain widget.
class PullFollow extends StatelessWidget {
  const PullFollow({super.key, required this.state, required this.sliver}) : child = null;
  const PullFollow.box({super.key, required this.state, required Widget this.child}) : sliver = null;
  final PullState state;
  final Widget? sliver;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
        valueListenable: state.stretch,
        child: sliver ?? child,
        builder: (context, d, inner) => sliver != null
            ? SliverPadding(padding: EdgeInsets.only(top: max(0, d)), sliver: inner)
            : Padding(padding: EdgeInsets.only(top: max(0, d)), child: inner),
      );
}

/// The line under the arc: the greeting's place on Home (they never show together), or the top of
/// a screen without an arc. Fades in and out; with Reduce Motion it simply appears.
class PullLine extends StatelessWidget {
  const PullLine({super.key, required this.state, required this.otherwise, this.center = false});
  final PullState state;
  final Widget otherwise;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ValueListenableBuilder<String?>(
      valueListenable: state.line,
      builder: (context, text, _) => AnimatedSize(
        duration: reduce ? Duration.zero : SitaraMotion.quick,
        alignment: Alignment.topLeft,
        child: AnimatedSwitcher(
          duration: reduce ? SitaraMotion.reduced : SitaraMotion.quick,
          child: text == null
              ? KeyedSubtree(key: const ValueKey('otherwise'), child: otherwise)
              : Align(
                  key: ValueKey(text),
                  alignment: center ? Alignment.center : Alignment.centerLeft,
                  child: Text(text,
                      textAlign: center ? TextAlign.center : TextAlign.start,
                      style: SitaraType.body(14.5, color: SitaraColors.inkSoft)),
                ),
        ),
      ),
    );
  }
}

/// The Bindu dot, breathing while [breathing] (and still under Reduce Motion).
class BreathingDot extends StatefulWidget {
  const BreathingDot({super.key, required this.breathing, this.color = const Color(0xFF6F5FA8)});
  final bool breathing;
  final Color color;

  @override
  State<BreathingDot> createState() => _BreathingDotState();
}

class _BreathingDotState extends State<BreathingDot> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BreathingDot old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.breathing && !reduce) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = Curves.easeInOut.transform(_c.value);
        return SizedBox(
          width: 18,
          height: 18,
          child: CustomPaint(painter: _DotPainter(widget.color, 1 + 0.5 * t)),
        );
      },
    );
  }
}

class _DotPainter extends CustomPainter {
  _DotPainter(this.color, this.halo);
  final Color color;
  final double halo;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, 7 * halo, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawCircle(c, 3.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.halo != halo;
}
