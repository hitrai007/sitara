import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/zodiac.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/profile.dart';
import '../reveal/reveal_screen.dart';
import 'birth_steps.dart';
import 'intro_step.dart';
import 'sign_reveal_steps.dart';

/// Onboarding (D17, D31, D41): intro, then one input per screen with small reveals between.
///   intro, name, date of birth, Sun sign reveal, birth time (or "I don't know"),
///   Moon sign reveal (or pick between two, D43), birth place, current location, then the reveal.
enum OnboardingStep { intro, name, dob, sunReveal, time, timeUnknown, moonReveal, birthPlace, currentPlace }

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _history = <OnboardingStep>[OnboardingStep.intro];
  NatalChart? _natal;
  TraitBank? _traits;

  OnboardingStep get _step => _history.last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_traits == null) {
      ProfileScope.read(context).repo.traits().then((t) {
        if (mounted) setState(() => _traits = t);
      });
    }
  }

  void _go(OnboardingStep next) => setState(() => _history.add(next));

  void _back() {
    if (_history.length > 1) setState(() => _history.removeLast());
  }

  Future<void> _afterTime() async {
    final p = ProfileScope.read(context);
    final persona = MockRepository.personaFor(dob: p.dob!, timeKnown: p.timeKnown);
    final natal = await p.repo.natalChart(persona);
    if (!mounted) return;
    p.update((p) {
      p.personaId = persona;
      p.mockDate = MockRepository.mockDateFor(DateTime.now());
      p.moonSign = natal.moonIsAmbiguous ? null : natal.moonSign;
      p.moonSignUserPicked = false;
    });
    setState(() => _natal = natal);
    _go(OnboardingStep.moonReveal);
  }

  void _finish() {
    Navigator.of(context).pushReplacement(calmRoute(const RevealScreen(), duration: SitaraMotion.slow));
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final traits = _traits;
    final Widget body = switch (_step) {
      OnboardingStep.intro => IntroStep(onBegin: () => _go(OnboardingStep.name)),
      OnboardingStep.name => NameStep(onBack: _back, onNext: () => _go(OnboardingStep.dob)),
      OnboardingStep.dob => DobStep(onBack: _back, onNext: () => _go(OnboardingStep.sunReveal)),
      OnboardingStep.sunReveal => SunRevealStep(
          sign: tropicalSunSign(p.dob!),
          traits: traits,
          onBack: _back,
          onNext: () => _go(OnboardingStep.time),
        ),
      OnboardingStep.time => TimeStep(
          onBack: _back,
          onNext: _afterTime,
          onDontKnow: () => _go(OnboardingStep.timeUnknown),
        ),
      OnboardingStep.timeUnknown => TimeUnknownStep(onBack: _back, onNext: _afterTime),
      OnboardingStep.moonReveal => MoonRevealStep(
          natal: _natal,
          sunSign: tropicalSunSign(p.dob!),
          traits: traits,
          onBack: _back,
          onNext: () => _go(OnboardingStep.birthPlace),
        ),
      OnboardingStep.birthPlace => PlaceStep.birth(onBack: _back, onNext: () => _go(OnboardingStep.currentPlace)),
      OnboardingStep.currentPlace => PlaceStep.current(onBack: _back, onNext: _finish),
    };

    return PopScope(
      canPop: _history.length <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: AnimatedSwitcher(
          duration: SitaraMotion.calm,
          switchInCurve: SitaraMotion.ease,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
          child: KeyedSubtree(key: ValueKey(_step), child: body),
        ),
      ),
    );
  }
}
