import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';

/// A time span such as "11:35am to 12:30pm" on one line: it shrinks to fit instead of wrapping, so a
/// long span never breaks into two big lines (Hitesh, 16 Dec 2026). Short spans keep their full size.
class OneLineTime extends StatelessWidget {
  const OneLineTime(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text, style: style, maxLines: 1, softWrap: false),
      );
}

/// The one primary action on a screen. A soft pill that fades when disabled.
class SitaraButton extends StatelessWidget {
  const SitaraButton({super.key, required this.label, required this.onPressed, this.dark = false});
  final String label;
  final VoidCallback? onPressed;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = dark ? SitaraColors.paper : SitaraColors.ink;
    final fg = dark ? SitaraColors.night : SitaraColors.paper;
    return AnimatedOpacity(
      duration: SitaraMotion.quick,
      opacity: enabled ? 1 : 0.35,
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: bg,
            disabledForegroundColor: fg,
            shape: const StadiumBorder(),
            elevation: 0,
          ),
          onPressed: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          child: Text(label, style: SitaraType.body(16, color: fg, weight: FontWeight.w500, height: 1)),
        ),
      ),
    );
  }
}

/// A secondary action that reads as text.
class QuietButton extends StatelessWidget {
  const QuietButton({super.key, required this.label, required this.onPressed, this.color = SitaraColors.inkSoft});
  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(foregroundColor: color, shape: const StadiumBorder()),
      onPressed: () {
        HapticFeedback.selectionClick();
        onPressed();
      },
      child: Text(label, style: SitaraType.body(15, color: color, weight: FontWeight.w500, height: 1)),
    );
  }
}

/// Today's greeting-first arrival (1.0.2) around the reading below the greeting. Before 1.0.4 the
/// reading's [FadeRise] stagger was switched off there (the whole reading faded in at once behind the
/// greeting), so the one-line-at-a-time entrance Yesterday and Tomorrow have never showed on Today
/// (Hitesh, 11 Dec 2026). Now, while [play] is true, each [FadeRise] below waits [after] (until the
/// reading is visible) and then plays its own delay; once the arrival has played, they show at once.
class RevealAfter extends InheritedWidget {
  const RevealAfter({super.key, required this.play, required this.after, required super.child});
  final bool play;
  final Duration after;

  @override
  bool updateShouldNotify(RevealAfter old) => false; // read once, when each FadeRise starts
}

/// Fades and rises its child in after [delay]. Used to stagger text on every screen.
class FadeRise extends StatefulWidget {
  const FadeRise(
      {super.key, required this.child, this.delay = Duration.zero, this.duration = SitaraMotion.slow, this.still = false});

  /// Already in place when first built (the screen around it does the one fade).
  final bool still;
  final Widget child;
  final Duration delay;
  final Duration duration;

  @override
  State<FadeRise> createState() => _FadeRiseState();
}

class _FadeRiseState extends State<FadeRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: SitaraMotion.ease);

  bool _started = false;
  bool _rise = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Inside Today's greeting-first arrival (1.0.4): the arrival decides. Playing, the stagger starts
    // when the reading becomes visible, after the greeting; already played, everything is in place.
    final reveal = context.dependOnInheritedWidgetOfExactType<RevealAfter>();
    if (reveal != null && !reveal.play) {
      _c.value = 1;
      return;
    }
    if (widget.still && reveal == null) {
      _c.value = 1;
      return;
    }
    // Reduce Motion: one short fade, no rise and no waiting in turn (1.0.0).
    if (lessMotion(context)) {
      _rise = false;
      _c.duration = SitaraMotion.reduced;
      _c.forward();
      return;
    }
    Future.delayed(widget.delay + (reveal?.after ?? Duration.zero), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _a,
      child: SlideTransition(
        position: Tween(begin: Offset(0, _rise ? 0.15 : 0), end: Offset.zero).animate(_a),
        child: widget.child,
      ),
    );
  }
}

/// Layout for one onboarding question: a question, an optional hint, the input, one action.
class StepLayout extends StatelessWidget {
  const StepLayout({
    super.key,
    required this.question,
    this.hint,
    required this.child,
    required this.action,
    this.secondary,
    this.onBack,
    this.step,
    this.totalSteps = 5,
  });

  final String question;
  final String? hint;
  final Widget child;
  final Widget action;
  final Widget? secondary;
  final VoidCallback? onBack;
  final int? step;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  if (onBack != null)
                    IconButton(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded, color: SitaraColors.muted),
                      tooltip: 'Back',
                    ),
                  const Spacer(),
                  if (step != null) _StepDots(step: step!, total: totalSteps),
                ],
              ),
            ),
            const SizedBox(height: 32),
            FadeRise(child: Text(question, style: SitaraType.display(32))),
            if (hint != null) ...[
              const SizedBox(height: 12),
              FadeRise(
                delay: const Duration(milliseconds: 120),
                child: Text(hint!, style: SitaraType.body(15, color: SitaraColors.muted)),
              ),
            ],
            const SizedBox(height: 36),
            Expanded(child: FadeRise(delay: const Duration(milliseconds: 240), child: child)),
            if (secondary != null) Center(child: secondary!),
            const SizedBox(height: 8),
            action,
          ],
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.step, required this.total});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= total; i++)
          AnimatedContainer(
            duration: SitaraMotion.calm,
            curve: SitaraMotion.ease,
            margin: const EdgeInsets.only(left: 6),
            width: i == step ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i <= step ? SitaraColors.ink : SitaraColors.paperDeep,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

/// A small labelled chip that always names the sign type (D27): "Moon sign  Scorpio".
class SignChip extends StatelessWidget {
  const SignChip({super.key, required this.kind, required this.sign, this.dark = false});
  final String kind; // 'Sun sign' or 'Moon sign'
  final String sign;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? SitaraColors.paper : SitaraColors.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(kind.toUpperCase(), style: SitaraType.label(10, color: fg.withValues(alpha: 0.55))),
          const SizedBox(height: 4),
          Text(sign, style: SitaraType.display(18, color: fg)),
        ],
      ),
    );
  }
}

/// A quiet close (×) at the top right of a tall bottom sheet (6 Dec 2026). An iPhone has no back
/// gesture for sheets, and a sheet that fills the screen leaves almost no dim strip to tap, so Richa
/// had no way out of "Send a good wish". Same on Android and iPhone; muted, nothing decorative.
class SheetClose extends StatelessWidget {
  const SheetClose({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(children: [
        child,
        Positioned(
          top: 0,
          right: 6,
          child: IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: SitaraColors.muted, size: 22),
            tooltip: 'Close',
          ),
        ),
      ]);
}
