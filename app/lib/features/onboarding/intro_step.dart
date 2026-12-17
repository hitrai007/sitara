import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../services/invites.dart';
import '../../services/local_store.dart';
import '../../widgets/intro_stars.dart';
import '../../data/models.dart';
import '../../services/engine.dart';

/// The name on an invite this install arrived with (v0.7.0 friend loop).
String? _inviter() {
  final r = LocalStore.instance.pendingInvite;
  return r == null ? null : InviteService.parse(r)?.from;
}

class IntroStep extends StatefulWidget {
  const IntroStep({super.key, required this.onBegin});
  final VoidCallback onBegin;

  @override
  State<IntroStep> createState() => _IntroStepState();
}

class _IntroStepState extends State<IntroStep> with SingleTickerProviderStateMixin {
  final _bindu = GlobalKey();
  String? _story; // 'birth_time' or 'new' when this install came from an invite (6 Dec 2026)

  @override
  void initState() {
    super.initState();
    // Nothing is logged here (1.0.5): no event is stored or sent before the birth date screen's
    // Continue, which is the consent tap (docs/analytics.md).
    _readInvite();
  }

  /// The invite's story, and for story 1 the birth date and place the inviter typed, which pre-fill
  /// onboarding so the friend only adds the time (they can change both).
  Future<void> _readInvite() async {
    final raw = LocalStore.instance.pendingInvite;
    final inv = raw == null ? null : InviteService.parse(raw);
    if (inv == null) return;
    try {
      if (Engine.on) await Engine.instance!.signedIn();
      final got = await InviteService.get(inv.code);
      if (got == null || !mounted) return;
      final pre = got.prefill;
      final p = ProfileScope.read(context);
      if (got.story == 'birth_time' && pre != null && p.dob == null) {
        p.update((p) {
          if (pre['dob'] is String) p.dob = DateTime.tryParse(pre['dob'] as String);
          if (pre['birthPlace'] is Map) p.birthPlace = Place.fromJson((pre['birthPlace'] as Map).cast<String, dynamic>());
          p.prefilledBy = InviteService.firstName(got.name);
        });
      }
      setState(() => _story = got.story);
    } catch (_) {}
  }

  /// One thing at a time (17 Dec 2026, Hitesh: "this whole block of text coming at once"). The stars
  /// have the screen to themselves until they meet; then the headline, the first line, the second line
  /// and Begin each arrive on their own. Times are from when the screen opens, in milliseconds.
  static final _headlineAt = IntroStars.meetAt.inMilliseconds;
  static const _line1At = 4100;
  static const _line2At = 4850;
  static const _beginAt = 5850;
  static const _arriveFor = 1100;
  static const _total = _beginAt + _arriveFor;
  static const _ease = Cubic(.2, .7, .2, 1);

  /// The whole opening on one clock, so invite words that load late do not wait all over again.
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(milliseconds: _total));
  bool _skipped = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduce Motion or a screen reader: no wait, everything is simply there.
    if (lessMotion(context) || MediaQuery.accessibleNavigationOf(context)) {
      _clock.value = 1;
    } else if (!_clock.isAnimating && _clock.value == 0) {
      _clock.forward();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// A tap anywhere skips to the end: the same order in half a second, as the stars hurry home.
  void _skip() {
    if (_skipped || _clock.value == 1) return;
    setState(() => _skipped = true);
    _clock.animateTo(1, duration: const Duration(milliseconds: 500));
  }

  /// [child] keeps its place but stays unseen until [at], then fades in with a small rise. It cannot
  /// be pressed before then.
  Widget _arrive({required int at, required Widget child}) {
    final rise = _width(context) * 0.025;
    return AnimatedBuilder(
      animation: _clock,
      child: child,
      builder: (_, child) {
        final v = _ease.transform(((_clock.value * _total - at) / _arriveFor).clamp(0.0, 1.0));
        return IgnorePointer(
          ignoring: v == 0,
          child: Opacity(opacity: v, child: Transform.translate(offset: Offset(0, rise * (1 - v)), child: child)),
        );
      },
    );
  }

  /// Text sizes follow the screen's width, up to a large phone's.
  static double _width(BuildContext context) => min(MediaQuery.sizeOf(context).width, 480);

  /// The three versions of this screen share one look: a headline, then smaller lines under it.
  Widget _headline(String text) => Text(text, style: SitaraType.display(_width(context) * 0.084));
  Widget _line(String text) => Text(
        text,
        style: SitaraType.display(_width(context) * 0.051, color: SitaraColors.inkSoft).copyWith(height: 1.4),
      );

  @override
  Widget build(BuildContext context) {
    final onBegin = widget.onBegin;
    final stack = Stack(
      children: [
        Positioned.fill(child: IntroStars(target: _bindu, color: SitaraColors.dusk, hurry: _skipped)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The brand sits small at the top, so the question reads as the headline and nothing
                // looks like the user's name (Hitesh, 2 Dec 2026).
                FadeRise(child: Image.asset('assets/brand/wordmark.png', height: 30, semanticLabel: 'Sitara')),
                // The words sit about 40% down (16 Dec 2026): lower, the space the stars leave behind
                // looked empty once they had gathered.
                const Spacer(),
                // Where the stars gather into the Bindu (drawn by IntroStars).
                SizedBox(key: _bindu, height: 12, width: double.infinity),
                const SizedBox(height: 22),
                // An invite (6 Dec 2026): story 1 asks for the birth time; any other invite says who
                // wants to find your shared hour. Either way the inviter never sees the birth time.
                if (_inviter() != null && _story == 'birth_time') ...[
                  _arrive(
                    at: _headlineAt,
                    child: Text('FROM ${_inviter()!.toUpperCase()}', style: SitaraType.label(11, color: SitaraColors.dusk)),
                  ),
                  const SizedBox(height: 10),
                  _arrive(at: _headlineAt, child: _headline('${_inviter()} asked for your birth time')),
                  const SizedBox(height: 14),
                  _arrive(
                    at: _line1At,
                    child: _line('Add your birth time, and Sitara finds the exact hour that suits you both today. '
                        'You also get your own good hours, every day.'),
                  ),
                  const SizedBox(height: 12),
                  _arrive(
                    at: _line2At,
                    child: Text("${_inviter()} won't see your birth time. ${_inviter()} only sees your hour and your day together.",
                        style: SitaraType.body(14, color: SitaraColors.muted)),
                  ),
                ] else if (_inviter() != null) ...[
                  _arrive(
                    at: _headlineAt,
                    child: Text('${_inviter()} wants to find your shared hour',
                        style: SitaraType.body(15, color: SitaraColors.dusk)),
                  ),
                  const SizedBox(height: 10),
                  _arrive(at: _headlineAt, child: _headline('How is your day?')),
                  const SizedBox(height: 14),
                  _arrive(at: _line1At, child: _line('What the day ahead is like,\nand when it turns.')),
                  _arrive(at: _line2At, child: _line("${_inviter()} won't see your birth time.")),
                ] else ...[
                  // The welcome screen: the question is the headline, and the promise is the smaller
                  // answer under it, split at the comma (17 Dec 2026). Say what the app does, calmly,
                  // and nothing else.
                  _arrive(at: _headlineAt, child: _headline('How is your day?')),
                  const SizedBox(height: 14),
                  _arrive(at: _line1At, child: _line('See how today is likely to feel,')),
                  _arrive(at: _line2At, child: _line('and the hour that suits you best.')),
                ],
                const Spacer(flex: 2),
                _arrive(
                  at: _beginAt,
                  child: Column(
                    children: [
                      SitaraButton(label: _story == 'birth_time' ? 'Add my birth time' : 'Begin', onPressed: onBegin),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: _skip, child: stack);
  }
}

class NameStep extends StatefulWidget {
  const NameStep({super.key, required this.onBack, required this.onNext});
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<NameStep> createState() => _NameStepState();
}

class _NameStepState extends State<NameStep> {
  late final TextEditingController _c = TextEditingController(text: ProfileScope.read(context).name);
  final _focus = FocusNode();
  Timer? _focusLater;

  /// How long the screen takes to arrive: the onboarding cross-fade (`SitaraMotion.calm`, 520 ms)
  /// plus a little room, so the keyboard starts sliding up only once the fade is over.
  static const _arrival = Duration(milliseconds: 600);

  /// The longest we wait for the keyboard to finish closing before moving on anyway.
  static const _keyboardGone = Duration(milliseconds: 1000);

  @override
  void initState() {
    super.initState();
    // The keyboard opens after the screen has arrived, not on its first frame (9 Dec 2026). The stutter
    // Hitesh saw on this screen and the date screen came from the keyboard moving while a screen was
    // fading: each frame of the keyboard resizes the page, and during the fade that page is two whole
    // screens (the intro with its twinkling stars, and this one). City search, where the keyboard only
    // moves when nothing else is animating, was always smooth. Tapping the field earlier still works.
    _focusLater = Timer(_arrival, () {
      if (mounted && !_leaving) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusLater?.cancel();
    _focus.dispose();
    _c.dispose();
    super.dispose();
  }

  bool get _valid => _c.text.trim().isNotEmpty;

  bool _leaving = false;

  /// Closes the keyboard and waits until it is fully down (at most [_keyboardGone]) before [then], so
  /// the next screen does not fade in while the page is still resizing under a closing keyboard
  /// (stutter on a Galaxy S24 Ultra; v0.9.7 tried this but never actually waited, see below).
  Future<void> _leave(VoidCallback then) async {
    if (_leaving) return;
    _leaving = true;
    _focusLater?.cancel();
    FocusScope.of(context).unfocus();
    final until = DateTime.now().add(_keyboardGone);
    // Read the keyboard from the phone's view, not MediaQuery: inside a Scaffold that resizes for the
    // keyboard, MediaQuery's bottom inset is always 0, so v0.9.7's wait never waited at all.
    while (mounted && View.of(context).viewInsets.bottom > 0 && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    // _leaving stays true: this screen is on its way out (still tappable while it fades), and a fresh
    // NameStep is built if the person comes back.
    if (mounted) then();
  }

  void _submit() {
    if (!_valid || _leaving) return;
    ProfileScope.read(context).update((p) => p.name = _c.text.trim());
    _leave(widget.onNext);
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      step: 1,
      onBack: () => _leave(widget.onBack),
      question: 'What should we call you?',
      hint: 'Your first name is perfect.',
      action: SitaraButton(label: 'Continue', onPressed: _valid ? _submit : null),
      child: Align(
        alignment: Alignment.topLeft,
        child: TextField(
          controller: _c,
          focusNode: _focus,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
          style: SitaraType.display(30),
          decoration: InputDecoration(
            hintText: 'Your name',
            hintStyle: SitaraType.display(30, color: SitaraColors.paperDeep),
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: SitaraColors.paperDeep)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: SitaraColors.ink, width: 1.2)),
          ),
        ),
      ),
    );
  }
}
