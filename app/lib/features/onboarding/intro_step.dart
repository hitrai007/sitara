import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/starfield.dart';

class IntroStep extends StatelessWidget {
  const IntroStep({super.key, required this.onBegin});
  final VoidCallback onBegin;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: Starfield(color: SitaraColors.dusk, density: 0.5)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 3),
                FadeRise(
                  child: Text('Sitara', style: SitaraType.display(56, weight: FontWeight.w300)),
                ),
                const SizedBox(height: 12),
                FadeRise(
                  delay: const Duration(milliseconds: 300),
                  child: Text('How is your day?', style: SitaraType.display(26, color: SitaraColors.inkSoft)),
                ),
                const SizedBox(height: 24),
                FadeRise(
                  delay: const Duration(milliseconds: 600),
                  child: Text(
                    'A few calm words each morning about the day ahead, '
                    'written for you from the sky you were born under.',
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
                      // D12: consent before collecting birth data, as one quiet line.
                      Text(
                        'By continuing, you agree that Sitara uses your birth details only to write '
                        'your readings. They stay private.',
                        textAlign: TextAlign.center,
                        style: SitaraType.body(12, color: SitaraColors.muted, height: 1.45),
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
