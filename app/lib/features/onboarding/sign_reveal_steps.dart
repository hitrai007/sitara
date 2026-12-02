import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart' show TraitBank;
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/starfield.dart';

/// Shared layout for the small reveals between inputs (D41).
/// Motion theme: on a reveal, the background dots gather gently around the sign, then drift apart.
class _GatheringDots extends StatefulWidget {
  const _GatheringDots();

  @override
  State<_GatheringDots> createState() => _GatheringDotsState();
}

class _GatheringDotsState extends State<_GatheringDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600));
  late final Animation<double> _g = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 45),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 40),
  ]).animate(_c);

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
  Widget build(BuildContext context) =>
      Starfield(color: SitaraColors.dusk, density: 0.45, seed: 31, gather: _g, gatherTo: const Alignment(-0.45, -0.18));
}

class _RevealLayout extends StatelessWidget {
  const _RevealLayout({
    required this.kicker,
    required this.sign,
    required this.nickname,
    required this.line,
    this.footnote,
    this.extra,
    required this.actionLabel,
    required this.onNext,
    required this.onBack,
  });

  final String kicker;
  final String sign;
  final String? nickname;
  final String? line;
  final String? footnote;
  final Widget? extra;
  final String actionLabel;
  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned.fill(child: _GatheringDots()),
      SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(child: _column()),
          ),
        ),
      ),
    ),
    ]);
  }

  Widget _column() {
    return Padding(
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 48,
              child: IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, color: SitaraColors.muted),
                tooltip: 'Back',
              ),
            ),
            const Spacer(flex: 2),
            FadeRise(child: Text(kicker.toUpperCase(), style: SitaraType.label(12))),
            const SizedBox(height: 16),
            FadeRise(
              delay: const Duration(milliseconds: 250),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(sign, style: SitaraType.display(52, weight: FontWeight.w300)),
                  const SizedBox(width: 14),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('\u2726', style: SitaraType.display(26, color: SitaraColors.gold)),
                  ),
                ],
              ),
            ),
            if (nickname != null) ...[
              const SizedBox(height: 6),
              FadeRise(
                delay: const Duration(milliseconds: 600),
                child: Text(nickname!, style: SitaraType.display(20, color: SitaraColors.dusk)),
              ),
            ],
            if (line != null) ...[
              const SizedBox(height: 22),
              FadeRise(
                delay: const Duration(milliseconds: 1000),
                child: Text(line!, style: SitaraType.body(18, color: SitaraColors.inkSoft)),
              ),
            ],
            if (extra != null) ...[
              const SizedBox(height: 28),
              FadeRise(delay: const Duration(milliseconds: 1400), child: extra!),
            ],
            const Spacer(flex: 3),
            if (footnote != null)
              FadeRise(
                delay: const Duration(milliseconds: 1600),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(footnote!, style: SitaraType.body(13, color: SitaraColors.muted)),
                ),
              ),
            FadeRise(
              delay: const Duration(milliseconds: 1200),
              child: SitaraButton(label: actionLabel, onPressed: onNext),
            ),
          ],
        ),
      );
  }
}

class SunRevealStep extends StatefulWidget {
  const SunRevealStep({super.key, required this.sign, required this.traits, required this.onBack, required this.onNext});
  final String sign;
  final TraitBank? traits;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<SunRevealStep> createState() => _SunRevealStepState();
}

class _SunRevealStepState extends State<SunRevealStep> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.traits?.sun[widget.sign];
    return _RevealLayout(
      kicker: 'Your Sun sign',
      sign: widget.sign,
      nickname: t?.nickname,
      line: t?.line,
      footnote: 'This is the sign you probably know already. Next, the one most people never hear about.',
      actionLabel: 'Continue',
      onBack: widget.onBack,
      onNext: widget.onNext,
    );
  }
}

/// Moon sign reveal after birth time (D41). If the time is unknown and the Moon changed sign that
/// day, say so and let the user pick between the two (D43).
class MoonRevealStep extends StatefulWidget {
  const MoonRevealStep({
    super.key,
    required this.natal,
    required this.sunSign,
    required this.traits,
    required this.onBack,
    required this.onNext,
  });

  final NatalChart? natal;
  final String sunSign;
  final TraitBank? traits;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<MoonRevealStep> createState() => _MoonRevealStepState();
}

class _MoonRevealStepState extends State<MoonRevealStep> {
  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final natal = widget.natal;
    if (natal == null) return const Center(child: CircularProgressIndicator(strokeWidth: 1.5));

    // Unknown birth time and the Moon changed sign that day (about 40 to 45% of dates): ask one soft
    // question instead of making people pick a sign. Replaces the old pick screen (D43, 2 Dec 2026).
    if (natal.moonIsAmbiguous && p.moonSign == null) {
      final opts = natal.moonSignOptions!;
      return _MorningOrNight(
        onBack: widget.onBack,
        onAnswer: (answer) {
          HapticFeedback.mediumImpact();
          p.update((p) {
            p.moonSign = switch (answer) {
              'morning' => opts.first, // the sign the Moon held earlier in the day
              'night' => opts.last,
              _ => natal.moonSign ?? opts.first, // the sign it held for more of the day
            };
            p.moonSignUserPicked = answer == 'unsure';
          });
        },
      );
    }

    final sign = p.moonSign ?? natal.moonSign ?? '';
    final t = widget.traits?.moon[sign];
    return _RevealLayout(
      kicker: 'Your Moon sign',
      sign: sign,
      nickname: t?.nickname,
      line: t?.line,
      extra: Row(
        children: [
          SignChip(kind: 'Sun sign', sign: widget.sunSign),
          const SizedBox(width: 10),
          SignChip(kind: 'Moon sign', sign: sign),
        ],
      ),
      footnote: p.moonSignUserPicked
          ? 'This is the likelier one. Adding a birth time later will make it certain.'
          : 'In Vedic astrology your Moon sign shapes your feelings and your days. It is what Sitara reads from.',
      actionLabel: 'Continue',
      onBack: () {
        if (p.moonSignUserPicked) {
          p.update((p) => p.moonSign = null);
        } else {
          widget.onBack();
        }
      },
      onNext: widget.onNext,
    );
  }
}

class _MorningOrNight extends StatelessWidget {
  const _MorningOrNight({required this.onBack, required this.onAnswer});
  final VoidCallback onBack;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onAnswer(value),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SitaraColors.paperDeep, width: 1.2),
              ),
              child: Text(label, style: SitaraType.body(17, color: SitaraColors.ink, weight: FontWeight.w500)),
            ),
          ),
        );
    return StepLayout(
      step: 3,
      onBack: onBack,
      question: 'Were you born closer to morning or night?',
      hint: 'The Moon moved into a new sign on the day you were born. Even a rough guess helps.',
      action: const SizedBox.shrink(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          option('Closer to morning', 'morning'),
          option('Closer to night', 'night'),
          option("I'm not sure", 'unsure'),
        ],
      ),
    );
  }
}
