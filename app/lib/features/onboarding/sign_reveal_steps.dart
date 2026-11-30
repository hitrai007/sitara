import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/zodiac.dart';
import '../../data/models.dart';
import '../../data/repository.dart' show TraitBank;
import '../../state/profile.dart';
import '../../widgets/common.dart';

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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(child: _column()),
          ),
        ),
      ),
    );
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
                    child: Text(signGlyph[sign] ?? '', style: SitaraType.display(30, color: SitaraColors.gold)),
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

    if (natal.moonIsAmbiguous && p.moonSign == null) {
      return _MoonPicker(
        options: natal.moonSignOptions!,
        traits: widget.traits,
        onBack: widget.onBack,
        onPick: (s) {
          HapticFeedback.mediumImpact();
          p.update((p) {
            p.moonSign = s;
            p.moonSignUserPicked = true;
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
          ? 'You can change this any time, or add a birth time to know for sure.'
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

class _MoonPicker extends StatelessWidget {
  const _MoonPicker({required this.options, required this.traits, required this.onBack, required this.onPick});
  final List<String> options;
  final TraitBank? traits;
  final VoidCallback onBack;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      step: 3,
      onBack: onBack,
      question: 'The Moon changed sign on the day you were born.',
      hint: 'Without a birth time, your Moon sign could be either of these. Which feels more like you?',
      action: Text(
        'Not sure? Pick the one that sounds closer. You can change it later.',
        textAlign: TextAlign.center,
        style: SitaraType.body(13, color: SitaraColors.muted),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final s in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => onPick(s),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: SitaraColors.paperDeep, width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('$s Moon', style: SitaraType.display(24)),
                          const Spacer(),
                          Text(signGlyph[s] ?? '', style: SitaraType.display(22, color: SitaraColors.gold)),
                        ],
                      ),
                      if (traits?.moon[s] != null) ...[
                        const SizedBox(height: 4),
                        Text(traits!.moon[s]!.nickname, style: SitaraType.body(14, color: SitaraColors.dusk)),
                        const SizedBox(height: 8),
                        Text(traits!.moon[s]!.line, style: SitaraType.body(15)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
