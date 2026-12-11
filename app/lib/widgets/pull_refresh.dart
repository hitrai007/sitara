import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// Pull to refresh, Sitara's way (1.0.3, docs/pair-view.md section 4). No Material spinner: the
/// day arc's dot drops straight down from wherever it sits on the arc as you pull, breathes while the
/// check runs, and springs back. Then one calm line shows for a few seconds (core/refresh_lines.dart).
///
/// The screen's own scroll view must bounce at the top (BouncingScrollPhysics, which Home already
/// uses), so a pull is an overscroll past the top. Pulling past [_arm] and letting go runs [onRefresh].
class PullState {
  /// 0 at rest, 1 when a release would refresh.
  final drop = ValueNotifier<double>(0);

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
    drop.dispose();
    busy.dispose();
    line.dispose();
  }
}

class PullToRefresh extends StatefulWidget {
  const PullToRefresh({super.key, required this.state, required this.onRefresh, required this.child});
  final PullState state;

  /// Does the real check and returns the line to show.
  final Future<String?> Function() onRefresh;
  final Widget child;

  @override
  State<PullToRefresh> createState() => _PullToRefreshState();
}

class _PullToRefreshState extends State<PullToRefresh> {
  static const _arm = 72.0; // pixels past the top
  bool _armed = false;
  bool _ticked = false;

  Future<void> _run() async {
    final s = widget.state;
    if (s.busy.value) return;
    s.busy.value = true;
    s.drop.value = 1;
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
    s.drop.value = 0;
    s.say(text);
    if (text != null) SemanticsService.sendAnnouncement(View.of(context), text, Directionality.of(context));
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || widget.state.busy.value) return false;
    final over = -(n.metrics.pixels - n.metrics.minScrollExtent);
    if (n is ScrollUpdateNotification) {
      final dragging = n.dragDetails != null;
      if (dragging) {
        widget.state.drop.value = (over / _arm).clamp(0.0, 1.0);
        final armed = over >= _arm;
        if (armed && !_ticked) HapticFeedback.lightImpact(); // one light tick at the threshold
        _ticked = armed;
        _armed = armed;
      } else {
        // Let go: run if it was pulled far enough, otherwise the dot just springs back.
        if (_armed) {
          _armed = false;
          _ticked = false;
          unawaited(_run());
        } else if (over <= 0) {
          widget.state.drop.value = 0;
        } else {
          widget.state.drop.value = (over / _arm).clamp(0.0, 1.0);
        }
      }
    } else if (n is ScrollEndNotification) {
      if (_armed) {
        _armed = false;
        _ticked = false;
        unawaited(_run());
      } else if (!widget.state.busy.value) {
        widget.state.drop.value = 0;
      }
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

/// A lone dot for screens without the day arc (You and Riya): it drops and breathes the same way.
class PullDot extends StatelessWidget {
  const PullDot({super.key, required this.state});
  final PullState state;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: ListenableBuilder(
        listenable: Listenable.merge([state.drop, state.busy]),
        builder: (context, _) {
          final d = state.drop.value;
          if (d == 0 && !state.busy.value) return const SizedBox.shrink();
          return Align(
            alignment: Alignment.topCenter,
            child: Transform.translate(
              offset: Offset(0, 22 * d),
              child: BreathingDot(breathing: state.busy.value),
            ),
          );
        },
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
