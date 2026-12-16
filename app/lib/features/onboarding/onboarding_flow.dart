import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/zodiac.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/engine.dart';
import '../../services/local_store.dart';
import '../../services/analytics.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/launch_mark.dart';
import '../../widgets/starfield.dart';
import '../reveal/reveal_screen.dart';
import 'birth_steps.dart';
import 'intro_step.dart';
import 'sign_reveal_steps.dart';

/// Onboarding (D17, D31, D41): intro, then one input per screen with small reveals between.
///   intro, name, date of birth, Sun sign reveal, birth time (or "I don't know"),
///   Moon sign reveal (or pick between two, D43), birth place, current location, then the reveal.
enum OnboardingStep { intro, name, dob, sunReveal, time, timeUnknown, moonReveal, birthPlace, currentPlace, chart }

// With the real engine (Engine.on) the Moon sign needs the birth place first, so the order is:
//   ... birth time, birth place, current location, chart (a short wait), Moon sign reveal, reveal.

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> with WidgetsBindingObserver {
  final _history = <OnboardingStep>[OnboardingStep.intro];
  NatalChart? _natal;
  TraitBank? _traits;

  OnboardingStep get _step => _history.last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => LaunchMark.ready());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Setup events go as they happen (1.0.5): someone who leaves setup half way still counts. Before,
  /// they waited in the phone's queue until the home screen, so people who quit in setup were never
  /// seen. Nothing goes before consent ([_consented]).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _consented) unawaited(Analytics.flush());
  }

  bool get _consented => LocalStore.instance.consentAt != null;

  /// Continue on the birth date screen, under the consent line, is the agreement (D83; moved from
  /// the welcome screen's Begin in 1.0.5). The time is set once, so Back and Continue again does not
  /// move it. Then, in this order: the install source, the consent step, and the first send.
  void _consent() {
    if (!_consented) {
      LocalStore.instance.consentAt = DateTime.now().toUtc().toIso8601String();
      Analytics.install(); // first, so the funnel can be split by where people came from
      Analytics.log('onboard_step', {'step': 'consent'});
    }
    unawaited(Analytics.flush());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_traits == null) {
      ProfileScope.read(context).repo.traits().then((t) {
        if (mounted) setState(() => _traits = t);
      });
    }
  }

  void _go(OnboardingStep next) {
    // Onboarding funnel (docs/analytics.md): the screens that ask something, counts only.
    final step = switch (next) {
      OnboardingStep.name => 'name',
      OnboardingStep.dob => 'dob',
      OnboardingStep.time => 'time',
      OnboardingStep.birthPlace => 'place',
      OnboardingStep.currentPlace => 'city',
      _ => null,
    };
    // Nothing before consent (1.0.5): the welcome, name and birth date screens are never logged.
    if (step != null && _consented) {
      final p = ProfileScope.read(context);
      Analytics.log('onboard_step', {
        'step': step,
        if (step == 'place' || step == 'city')
          'time': p.timeMode == BirthTimeMode.unknown ? 'unknown' : (p.timeMode == BirthTimeMode.exact ? 'exact' : 'range'),
      });
      unawaited(Analytics.flush());
    }
    setState(() => _history.add(next));
  }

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

  void _afterTimeStep() => Engine.on ? _go(OnboardingStep.birthPlace) : _afterTime();

  bool _chartFailed = false;

  /// Real engine: save the details, start the first reading, and wait only for the chart.
  Future<void> _chartFromServer() async {
    final p = ProfileScope.read(context);
    if (_step != OnboardingStep.chart) _go(OnboardingStep.chart);
    setState(() => _chartFailed = false);
    final json = await Engine.instance!.startAndWaitForChart(p);
    if (!mounted) return;
    if (json == null) {
      setState(() => _chartFailed = true);
      return;
    }
    final natal = NatalChart.fromJson(json);
    p.update((p) {
      p.personaId = Engine.me;
      p.mockDate = null;
      p.moonSign = natal.moonIsAmbiguous ? null : natal.moonSign;
      p.moonSignUserPicked = false;
    });
    setState(() {
      _natal = natal;
      _history.removeLast(); // the wait is not a step to go back to
    });
    _go(OnboardingStep.moonReveal);
  }

  void _finish() {
    Analytics.log('onboard_step', {'step': 'reveal'});
    unawaited(Analytics.flush());
    Navigator.of(context).pushReplacement(calmRoute(const RevealScreen(), duration: SitaraMotion.slow));
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final traits = _traits;
    final Widget body = switch (_step) {
      // Begin only moves on: consent is on the birth date screen since 1.0.5.
      OnboardingStep.intro => IntroStep(onBegin: () => _go(OnboardingStep.name)),
      OnboardingStep.name => NameStep(onBack: _back, onNext: () => _go(OnboardingStep.dob)),
      OnboardingStep.dob => DobStep(
          onBack: _back,
          onNext: () {
            _consent();
            _go(OnboardingStep.sunReveal);
          },
        ),
      OnboardingStep.sunReveal => SunRevealStep(
          sign: tropicalSunSign(p.dob!),
          traits: traits,
          onBack: _back,
          onNext: () => _go(OnboardingStep.time),
        ),
      OnboardingStep.time => TimeStep(
          onBack: _back,
          onNext: _afterTimeStep,
          onDontKnow: () => _go(OnboardingStep.timeUnknown),
        ),
      OnboardingStep.timeUnknown => TimeUnknownStep(onBack: _back, onNext: _afterTimeStep),
      OnboardingStep.moonReveal => MoonRevealStep(
          natal: _natal,
          sunSign: tropicalSunSign(p.dob!),
          traits: traits,
          onBack: _back,
          onNext: Engine.on ? _finish : () => _go(OnboardingStep.birthPlace),
        ),
      OnboardingStep.birthPlace => PlaceStep.birth(onBack: _back, onNext: () => _go(OnboardingStep.currentPlace)),
      OnboardingStep.currentPlace => PlaceStep.current(onBack: _back, onNext: Engine.on ? _chartFromServer : _finish),
      OnboardingStep.chart => _ChartWait(failed: _chartFailed, onRetry: _chartFromServer, onBack: _back),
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

/// The short wait while the server works out the chart (usually a second or two).
class _ChartWait extends StatelessWidget {
  const _ChartWait({required this.failed, required this.onRetry, required this.onBack});
  final bool failed;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!failed) const ConvergingDots(),
            const SizedBox(height: 28),
            Text(failed ? "Couldn't reach Sitara just now." : 'Finding your Moon sign',
                textAlign: TextAlign.center, style: SitaraType.display(24)),
            const SizedBox(height: 10),
            Text(
                failed
                    ? 'Check your connection and try again.'
                    : 'It needs the exact sky at your birth. This takes a moment.',
                textAlign: TextAlign.center,
                style: SitaraType.body(15, color: SitaraColors.inkSoft, height: 1.5)),
            if (failed) ...[
              const SizedBox(height: 28),
              SitaraButton(label: 'Try again', onPressed: onRetry),
              TextButton(
                onPressed: onBack,
                style: TextButton.styleFrom(foregroundColor: SitaraColors.ink),
                child: Text('Back', style: SitaraType.body(15, color: SitaraColors.ink)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
