import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../services/invites.dart';
import '../../services/local_store.dart';
import '../../widgets/intro_stars.dart';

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

  @override
  Widget build(BuildContext context) {
    final onBegin = widget.onBegin;
    return Stack(
      children: [
        Positioned.fill(child: IntroStars(target: _bindu, color: SitaraColors.dusk)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The brand sits small at the top, so the question reads as the headline and nothing
                // looks like the user's name (Hitesh, 2 Dec 2026).
                FadeRise(child: Image.asset('assets/brand/wordmark.png', height: 30, semanticLabel: 'Sitara')),
                const Spacer(flex: 3),
                // Where the stars gather into the Bindu (drawn by IntroStars).
                SizedBox(key: _bindu, height: 12, width: double.infinity),
                const SizedBox(height: 22),
                if (_inviter() != null) ...[
                  FadeRise(
                    delay: const Duration(milliseconds: 150),
                    child: Text('${_inviter()} added you', style: SitaraType.body(15, color: SitaraColors.dusk)),
                  ),
                  const SizedBox(height: 10),
                ],
                FadeRise(
                  delay: const Duration(milliseconds: 300),
                  child: Text('How is your day?', style: SitaraType.display(44)),
                ),
                const SizedBox(height: 18),
                FadeRise(
                  delay: const Duration(milliseconds: 600),
                  child: Text(
                    'What the day ahead is like, and when it turns.',
                    style: SitaraType.body(17),
                  ),
                ),
                const Spacer(flex: 4),
                FadeRise(
                  delay: const Duration(milliseconds: 900),
                  child: Column(
                    children: [
                      SitaraButton(label: 'Begin', onPressed: onBegin),
                      const SizedBox(height: 16),
                      // D12 and D83: consent before collecting birth data, as one quiet line that
                      // says where they are kept, why, and how to undo it (approved 4 Dec 2026).
                      // "Settings" is tinted, not a link, so Begin stays the only action here.
                      Text.rich(
                        TextSpan(children: [
                          const TextSpan(
                              text: 'By continuing, you agree that your birth details are kept in your private '
                                  'account so Sitara can write your day. Delete them any time in '),
                          TextSpan(text: 'Settings', style: SitaraType.body(12, color: SitaraColors.dusk)),
                          const TextSpan(text: '.'),
                        ]),
                        textAlign: TextAlign.center,
                        style: SitaraType.body(12, color: SitaraColors.inkSoft, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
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

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _valid => _c.text.trim().isNotEmpty;

  void _submit() {
    if (!_valid) return;
    ProfileScope.read(context).update((p) => p.name = _c.text.trim());
    FocusScope.of(context).unfocus();
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      step: 1,
      onBack: widget.onBack,
      question: 'What should we call you?',
      hint: 'Your first name is perfect.',
      action: SitaraButton(label: 'Continue', onPressed: _valid ? _submit : null),
      child: Align(
        alignment: Alignment.topLeft,
        child: TextField(
          controller: _c,
          autofocus: true,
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
