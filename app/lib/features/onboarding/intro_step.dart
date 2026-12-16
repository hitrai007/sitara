import 'dart:async';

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

class _IntroStepState extends State<IntroStep> {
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

  /// The words arrive with the bindu (16 Dec 2026): the stars have the screen to themselves until
  /// they meet, then the text rises under the bindu. A tap anywhere skips the wait; with Reduce Motion
  /// or a screen reader on, there is no wait at all.
  bool _met = false;
  bool _skipped = false;
  Timer? _meeting;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_met || _meeting != null) return;
    if (lessMotion(context) || MediaQuery.accessibleNavigationOf(context)) {
      _met = true;
    } else {
      _meeting = Timer(IntroStars.meetAt, () => setState(() => _met = true));
    }
  }

  @override
  void dispose() {
    _meeting?.cancel();
    super.dispose();
  }

  void _skip() {
    if (_met) return;
    _meeting?.cancel();
    setState(() => _met = _skipped = true);
  }

  /// [child] keeps its place but stays unseen until the stars meet, then rises after [delay].
  Widget _arrive({required int delay, required Widget child}) => _met
      ? FadeRise(delay: Duration(milliseconds: delay), child: child)
      : Visibility.maintain(visible: false, child: IgnorePointer(child: child));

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
                // High on the screen, close under the wordmark (16 Dec 2026): lower down, the space the
                // stars leave behind looked empty once they had gathered.
                const Spacer(),
                // Where the stars gather into the Bindu (drawn by IntroStars).
                SizedBox(key: _bindu, height: 12, width: double.infinity),
                const SizedBox(height: 22),
                // An invite (6 Dec 2026): story 1 asks for the birth time; any other invite says who
                // wants to find your shared hour. Either way the inviter never sees the birth time.
                if (_inviter() != null && _story == 'birth_time') ...[
                  _arrive(
                    delay: 0,
                    child: Text('FROM ${_inviter()!.toUpperCase()}', style: SitaraType.label(11, color: SitaraColors.dusk)),
                  ),
                  const SizedBox(height: 10),
                  _arrive(
                    delay: 150,
                    child: Text('${_inviter()} asked for your birth time', style: SitaraType.display(36)),
                  ),
                  const SizedBox(height: 16),
                  _arrive(
                    delay: 450,
                    child: Text(
                      'Add your birth time, and Sitara finds the exact hour that suits you both today. '
                      'You also get your own good hours, every day.',
                      style: SitaraType.body(17),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _arrive(
                    delay: 600,
                    child: Text("${_inviter()} won't see your birth time. ${_inviter()} only sees your hour and your day together.",
                        style: SitaraType.body(14, color: SitaraColors.muted)),
                  ),
                ] else if (_inviter() != null) ...[
                  _arrive(
                    delay: 0,
                    child: Text('${_inviter()} wants to find your shared hour',
                        style: SitaraType.body(15, color: SitaraColors.dusk)),
                  ),
                  const SizedBox(height: 10),
                  _arrive(
                    delay: 150,
                    child: Text('How is your day?', style: SitaraType.display(44)),
                  ),
                  const SizedBox(height: 18),
                  _arrive(
                    delay: 450,
                    child: Text(
                      "What the day ahead is like, and when it turns. ${_inviter()} won't see your birth time.",
                      style: SitaraType.body(17),
                    ),
                  ),
                ] else ...[
                  // The welcome screen (1.0.5, approved 15 Dec 2026): say what the app does, calmly,
                  // and nothing else. "How is your day?" is now the small line above the headline.
                  _arrive(
                    delay: 0,
                    child: Text('How is your day?', style: SitaraType.body(17, color: SitaraColors.dusk)),
                  ),
                  const SizedBox(height: 14),
                  _arrive(
                    delay: 150,
                    child: Text(
                      'See how today is likely to feel, and the hour that suits you best.',
                      style: SitaraType.display(34).copyWith(height: 1.16),
                    ),
                  ),
                ],
                const Spacer(flex: 4),
                _arrive(
                  delay: 750,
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
