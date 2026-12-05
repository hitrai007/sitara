import 'dart:async';
import '../../services/analytics.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../services/local_store.dart';
import '../../widgets/common.dart';

/// "Ask Sitara", a coming-soon door (badge "Coming soon" since 5 Dec 2026; was "Early access") (approved by Hitesh 3 Dec 2026, redesigned 4 Dec 2026).
/// It sits right after "The day in parts", where a question is most likely. The placeholder types
/// example questions built from the reading, so people see what they can ask. Questions stay on
/// the phone (D12) and the first reply says honestly that answers are not open yet. No price.
class AskSitaraTile extends StatefulWidget {
  const AskSitaraTile({super.key, required this.questions});
  final List<String> questions;

  @override
  State<AskSitaraTile> createState() => _AskSitaraTileState();
}

class _AskSitaraTileState extends State<AskSitaraTile> {
  final _c = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _q = 0; // which example
  int _chars = 0; // how much of it is typed
  int _dir = 1; // 1 typing, 0 holding, -1 erasing

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _timer = Timer(const Duration(milliseconds: 1200), _tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.of(context).disableAnimations;

  /// Types out, holds, erases, then the next question. Stops while the field has focus or text.
  /// With "remove animations" on, whole questions swap every few seconds instead.
  void _tick() {
    if (!mounted || widget.questions.isEmpty) return;
    if (_focus.hasFocus || _c.text.isNotEmpty) {
      _timer = Timer(const Duration(seconds: 1), _tick);
      return;
    }
    final q = widget.questions[_q % widget.questions.length];
    Duration next;
    if (_still) {
      setState(() {
        _q++;
        _chars = widget.questions[_q % widget.questions.length].length;
      });
      next = const Duration(milliseconds: 3500);
    } else if (_dir == 1) {
      setState(() => _chars++);
      if (_chars >= q.length) _dir = 0;
      next = Duration(milliseconds: _dir == 0 ? 1800 : 55);
    } else if (_dir == 0) {
      _dir = -1;
      next = const Duration(milliseconds: 22);
    } else {
      setState(() => _chars--);
      if (_chars <= 0) {
        _dir = 1;
        _q++;
        next = const Duration(milliseconds: 400);
      } else {
        next = const Duration(milliseconds: 22);
      }
    }
    _timer = Timer(next, _tick);
  }

  Future<void> _send() async {
    final q = _c.text.trim();
    if (q.isEmpty) return;
    HapticFeedback.lightImpact();
    LocalStore.instance.addAskQuestion(q);
    Analytics.log('ask_sent'); // the question itself never leaves the phone
    _c.clear();
    FocusScope.of(context).unfocus();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: SitaraColors.paper,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ASK SITARA  ·  COMING SOON', style: SitaraType.label(11, color: SitaraColors.dusk)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(color: SitaraColors.paperDeep, borderRadius: BorderRadius.circular(16)),
              child: Text(q, style: SitaraType.body(15, color: SitaraColors.ink)),
            ),
            const SizedBox(height: 18),
            Text('Not open yet.', style: SitaraType.display(24)),
            const SizedBox(height: 10),
            Text("You're on the list, and we'll tell you here when it opens.",
                style: SitaraType.body(15.5, color: SitaraColors.inkSoft, height: 1.5)),
            const SizedBox(height: 24),
            SitaraButton(label: 'Okay', onPressed: () => Navigator.of(ctx).pop()),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final typing = !_focus.hasFocus && _c.text.isEmpty && widget.questions.isNotEmpty;
    final example = widget.questions.isEmpty ? '' : widget.questions[_q % widget.questions.length];
    final shown = example.substring(0, _chars.clamp(0, example.length));
    final canSend = _c.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: SitaraColors.paperDeep,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Ask Sitara', style: SitaraType.display(21)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: SitaraColors.dusk.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text('COMING SOON', style: SitaraType.label(10, color: SitaraColors.dusk)),
          ),
        ]),
        const SizedBox(height: 4),
        Text('Talk through your day, the people in it, or your home.',
            style: SitaraType.body(14, color: SitaraColors.inkSoft)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
          decoration: BoxDecoration(
            color: SitaraColors.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SitaraColors.dusk.withValues(alpha: 0.18)),
          ),
          child: Row(children: [
            Expanded(
              child: Stack(alignment: Alignment.centerLeft, children: [
                if (typing)
                  IgnorePointer(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: shown),
                        if (!_still)
                          const WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: _Caret(),
                          ),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SitaraType.body(14.5, color: SitaraColors.muted),
                    ),
                  ),
                TextField(
                  controller: _c,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  onChanged: (_) => setState(() {}),
                  style: SitaraType.body(15, color: SitaraColors.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: typing ? null : 'What would you like to ask?',
                    hintStyle: SitaraType.body(14.5, color: SitaraColors.muted),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 6),
            Material(
              color: canSend ? SitaraColors.ink : SitaraColors.paperDeep,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: canSend ? _send : null,
                child: SizedBox.square(
                  dimension: 32,
                  child: Icon(Icons.arrow_upward_rounded, size: 17, color: canSend ? SitaraColors.paper : SitaraColors.muted, semanticLabel: 'Ask'),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Caret extends StatefulWidget {
  const _Caret();

  @override
  State<_Caret> createState() => _CaretState();
}

class _CaretState extends State<_Caret> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: _c.value < 0.5 ? 1 : 0,
        child: Container(width: 1.5, height: 16, margin: const EdgeInsets.only(left: 1), color: SitaraColors.dusk),
      ),
    );
  }
}

/// Example questions for the typing placeholder, built from the reading: one from the slowest part
/// of the day, one about a person on "This day is for", one about tomorrow, one about the home.
List<String> askExamples(ReadingV5? v5, List<String> friends, int nowMinutes) {
  final out = <String>[];
  final parts = v5?.parts ?? const <DayPart>[];
  final slow = RegExp(r'low|slow|patchy|heavy|stuck|quiet|careful', caseSensitive: false);
  // The band says which part is slow (v0.9.3); the words are the fallback for preview data.
  final pick = parts.where((x) => x.band != null ? x.hard : slow.hasMatch(x.feel)).firstOrNull ?? parts.firstOrNull;
  if (pick != null) {
    // "Still clear and bright" asks about "clear", not "still clear".
    final feel = pick.feel.replaceFirst(RegExp(r'^Still ', caseSensitive: false), '')
        .split(RegExp(r',| and | then ')).first.trim().toLowerCase();
    out.add(feel.startsWith('a ')
        ? 'Why is my ${pick.name.toLowerCase()} $feel?' // "A slow patch"
        : 'Why does my ${pick.name.toLowerCase()} feel $feel?');
  }
  out.add(friends.isNotEmpty ? 'Is tonight good to talk to ${friends.first}?' : 'Is tonight good for a hard conversation?');
  out.add('Should I speak up tomorrow?');
  out.add('Where should my desk face?');
  return out;
}
