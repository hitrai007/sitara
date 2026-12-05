import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart' show TraitBank;
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/constellation.dart';
import '../../widgets/starfield.dart';

/// Shared layout for the small reveals between inputs (D41).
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

  // The back arrow, the footnote and the button stay put; only the sign and its lines scroll when
  // a small screen or large text needs more room (fix 4 Dec 2026: the button was pushed off the
  // bottom on an iPhone 17 and with large text on Android).
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned.fill(child: Starfield(color: SitaraColors.dusk, density: 0.4, seed: 31)),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 48,
              child: IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded, color: SitaraColors.muted),
                tooltip: 'Back',
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(child: _content()),
                  ),
                ),
              ),
            ),
            if (footnote != null)
              FadeRise(
                delay: const Duration(milliseconds: 1600),
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 16),
                  child: Text(footnote!, style: SitaraType.body(13, color: SitaraColors.muted)),
                ),
              ),
            FadeRise(
              delay: const Duration(milliseconds: 1200),
              child: SitaraButton(label: actionLabel, onPressed: onNext),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
            const Spacer(flex: 2),
            // The sign's constellation forms in the open space right above the word (v0.6.0).
            Builder(builder: (context) {
              final tp = TextPainter(
                text: TextSpan(text: sign, style: SitaraType.display(52, weight: FontWeight.w300)),
                textDirection: TextDirection.ltr,
              )..layout();
              return Constellation(sign: sign, width: tp.width.clamp(150.0, 280.0));
            }),
            const SizedBox(height: 18),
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
          ],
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
