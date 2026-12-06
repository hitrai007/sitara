import 'package:flutter/gestures.dart';
import '../../services/analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../content/planets.dart';
import 'package:url_launcher/url_launcher.dart';

Color bandColor(Band b) => switch (b) {
      Band.strong => SitaraColors.strong,
      Band.good => SitaraColors.good,
      Band.steady => SitaraColors.steady,
      Band.careful => SitaraColors.careful,
      Band.rough => SitaraColors.rough,
    };

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: SitaraType.label(11, color: SitaraColors.muted));
}

/// Highlights clock times (like 1:03pm or 6 to 8pm) in dusk violet, the only place that colour is used.
List<InlineSpan> timeSpans(String text, TextStyle base) {
  final re = RegExp(r'\b\d{1,2}(:\d{2})?(am|pm)?( to \d{1,2}(:\d{2})?)?(am|pm)\b');
  final spans = <InlineSpan>[];
  var i = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > i) spans.add(TextSpan(text: text.substring(i, m.start), style: base));
    spans.add(TextSpan(text: m.group(0), style: base.copyWith(color: SitaraColors.dusk)));
    i = m.end;
  }
  if (i < text.length) spans.add(TextSpan(text: text.substring(i), style: base));
  return spans;
}

/// Option A from the review: type only. Your hour, and a window to leave empty when there is one.
class HourBlock extends StatelessWidget {
  const HourBlock({
    super.key,
    required this.best,
    required this.avoid,
    required this.cityName,
    this.showCity = false,
    this.bestLabel = 'Best hour',
  });
  final String bestLabel;
  final WindowLine? best;
  final WindowLine? avoid;
  final String cityName;
  final bool showCity; // only when the city's clock differs from the phone's

  @override
  Widget build(BuildContext context) {
    if (best == null && avoid == null) {
      // Polar regions: no sunrise, no windows. A gentle fallback, not an error.
      return Text('No clear sunrise in $cityName today, so no hours to pick. Go by how you feel.',
          style: SitaraType.body(15, color: SitaraColors.muted));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (best != null) _row(bestLabel, best!, SitaraColors.dusk),
        if (best != null && avoid != null) const SizedBox(height: 22),
        if (avoid != null) _row('Leave empty', avoid!, SitaraColors.ink),
        if (showCity) ...[
          const SizedBox(height: 14),
          Text('Times in $cityName', style: SitaraType.body(12, color: SitaraColors.muted)),
        ],
      ],
    );
  }

  Widget _row(String label, WindowLine w, Color timeColor) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(label, style: SitaraType.body(14, color: SitaraColors.muted)),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatSpan(w.window.start, w.window.end), style: SitaraType.display(24, color: timeColor)),
                const SizedBox(height: 2),
                Text(w.text, style: SitaraType.body(15)),
              ],
            ),
          ),
        ],
      );
}

/// The day in three parts. Replaces the repeating paragraphs.
class ChapterList extends StatelessWidget {
  const ChapterList({super.key, required this.chapters});
  final List<Chapter> chapters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('How the day runs'),
        const SizedBox(height: 14),
        for (final c in chapters)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.label, style: SitaraType.body(14, color: SitaraColors.ink, weight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(c.text, style: SitaraType.body(16)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Only the two or three areas that moved, as "Lean into" and "Go easy on". Empty groups are hidden.
class AreaList extends StatelessWidget {
  const AreaList({super.key, required this.areas});
  final List<AreaLine> areas;

  @override
  Widget build(BuildContext context) {
    final lean = [for (final a in areas) if (a.lean) a];
    final easy = [for (final a in areas) if (!a.lean) a];
    Widget group(String label, List<AreaLine> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionLabel(label),
            const SizedBox(height: 10),
            for (final a in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '${areaLabel[a.area] ?? a.area}. ',
                      style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w600)),
                  ...timeSpans(a.text, SitaraType.body(16)),
                ])),
              ),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (lean.isNotEmpty) group('Lean into', lean),
        if (lean.isNotEmpty && easy.isNotEmpty) const SizedBox(height: 14),
        if (easy.isNotEmpty) group('Go easy on', easy),
      ],
    );
  }
}

/// "Why this" and "What you can do": subtle, expand in place (D23, D35).
class ExpandSection extends StatefulWidget {
  const ExpandSection({super.key, required this.title, required this.child, this.onOpen});
  final String title;
  final Widget child;
  final VoidCallback? onOpen;

  @override
  State<ExpandSection> createState() => _ExpandSectionState();
}

class _ExpandSectionState extends State<ExpandSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _open = !_open);
            if (_open) widget.onOpen?.call();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                Expanded(child: Text(widget.title, style: SitaraType.display(20))),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: SitaraMotion.calm,
                  curve: SitaraMotion.ease,
                  child: const Icon(Icons.expand_more_rounded, color: SitaraColors.muted),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: SitaraMotion.calm,
          curve: SitaraMotion.ease,
          alignment: Alignment.topCenter,
          child: _open
              ? AnimatedOpacity(
                  opacity: 1,
                  duration: SitaraMotion.calm,
                  child: Padding(padding: const EdgeInsets.only(bottom: 12), child: widget.child),
                )
              : const SizedBox(width: double.infinity),
        ),
        const Divider(height: 1, color: SitaraColors.paperDeep),
      ],
    );
  }
}

class WhyContent extends StatelessWidget {
  const WhyContent({
    super.key,
    required this.sunSign,
    required this.moonSign,
    required this.why,
    required this.basedOn,
    required this.onEdit,
    this.timeKnown = true,
    this.tagged = false,
  });
  final bool tagged; // v0.5: titles are small tags naming what each line explains
  final String sunSign;
  final String moonSign;
  final List<WhyItem> why;
  final String basedOn; // "born 15 January 1995, 7:30am, Mumbai"
  final VoidCallback onEdit;
  final bool timeKnown;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // D28: Sun sign shown next to the Moon sign, clearly labelled.
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SignChip(kind: 'Moon sign', sign: moonSign),
            SignChip(kind: 'Sun sign', sign: sunSign),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Sitara reads from your Moon sign, the Vedic way. Your Sun sign is the one from magazines.',
          style: SitaraType.body(13, color: SitaraColors.muted),
        ),
        const SizedBox(height: 18),
        for (final w in why)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tagged)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                        border: Border.all(color: SitaraColors.paperDeep), borderRadius: BorderRadius.circular(5)),
                    child: Text(w.title, style: SitaraType.label(10)),
                  )
                else
                  Text(w.title, style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                PlanetText(w.text, style: SitaraType.body(15.5)),
              ],
            ),
          ),
        // Seeing your own inputs builds trust, and lets you fix them (2 Dec 2026).
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text('Based on: $basedOn.', style: SitaraType.body(13.5, color: SitaraColors.muted)),
            ),
            QuietButton(label: 'Edit', onPressed: onEdit, color: SitaraColors.dusk),
          ],
        ),
        if (!timeKnown)
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(
              label: 'Know your birth time? Add it for sharper hours',
              onPressed: onEdit,
              color: SitaraColors.dusk,
            ),
          ),
      ],
    );
  }
}

/// Text where planet names are tappable and open a short explainer sheet.
class PlanetText extends StatefulWidget {
  const PlanetText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  State<PlanetText> createState() => _PlanetTextState();
}

class _PlanetTextState extends State<PlanetText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final terms = Glossary.instance.byTerm;
    if (terms.isEmpty) return Text(widget.text, style: widget.style);
    final re = RegExp('\\b(${terms.keys.map(RegExp.escape).join('|')})\\b');
    final spans = <InlineSpan>[];
    var i = 0;
    for (final m in re.allMatches(widget.text)) {
      if (m.start > i) spans.add(TextSpan(text: widget.text.substring(i, m.start)));
      final info = terms[m.group(1)]!;
      final rec = TapGestureRecognizer()
        ..onTap = () {
          if (info.kind == 'planet') Analytics.log('planet_tap', {'planet': info.name});
          showPlanetSheet(context, info);
        };
      _recognizers.add(rec);
      spans.add(TextSpan(
        text: m.group(0),
        recognizer: rec,
        style: const TextStyle(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted),
      ));
      i = m.end;
    }
    if (i < widget.text.length) spans.add(TextSpan(text: widget.text.substring(i)));
    return Text.rich(TextSpan(style: widget.style, children: spans));
  }
}

Future<void> showPlanetSheet(BuildContext context, GlossaryEntry info) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(info.name, style: SitaraType.display(26)),
            if (info.line.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(info.line, style: SitaraType.body(16, color: SitaraColors.dusk)),
            ],
            const SizedBox(height: 10),
            Text(info.body, style: SitaraType.body(16)),
            const SizedBox(height: 16),
            QuietButton(
              label: 'Read more on sitara.today',
              color: SitaraColors.dusk,
              onPressed: () => launchUrl(info.url, mode: LaunchMode.inAppBrowserView),
            ),
          ],
        ),
      ),
    ),
  );
}

class RemedyContent extends StatelessWidget {
  const RemedyContent({super.key, required this.remedies, this.callback, this.intro = ''});
  final List<Remedy> remedies;
  final String? callback;
  final String intro; // one plain line that links the remedies to the reading

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (intro.isNotEmpty) ...[
          PlanetText(intro, style: SitaraType.body(16)),
          const SizedBox(height: 16),
        ],
        if (callback != null) ...[
          Text(callback!, style: SitaraType.display(17, color: SitaraColors.dusk).copyWith(fontStyle: FontStyle.italic)),
          const SizedBox(height: 18),
        ],
        for (final r in remedies)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: SitaraColors.paperDeep),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: SitaraType.display(20)),
                const SizedBox(height: 8),
                PlanetText(r.text, style: SitaraType.body(15.5)),
                const SizedBox(height: 8),
                PlanetText(r.why, style: SitaraType.body(13.5, color: SitaraColors.muted)),
              ],
            ),
          ),
      ],
    );
  }
}

class FakeDoorTile extends StatelessWidget {
  const FakeDoorTile({
    super.key,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String id;
  final String title;
  final String subtitle;
  final void Function(String id, String title) onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => onTap(id, title),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: SitaraColors.ink.withValues(alpha: 0.04),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SitaraType.body(15.5, color: SitaraColors.ink, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: SitaraType.body(13, color: SitaraColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.arrow_forward_rounded, size: 18, color: SitaraColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Coming soon (D3). One follow-up question first, because an answer is a far stronger signal than a
/// tap. Then "launching soon" with an optional note.
Future<void> showFakeDoorSheet(BuildContext context, {required String id, required String title}) {
  final p = ProfileScope.read(context);
  p.update((p) => p.fakeDoorTaps[id] = (p.fakeDoorTaps[id] ?? 0) + 1);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SheetClose(child: _FakeDoorSheet(id: id, title: title)),
    ),
  );
}

class _FakeDoorSheet extends StatefulWidget {
  const _FakeDoorSheet({required this.id, required this.title});
  final String id;
  final String title;

  @override
  State<_FakeDoorSheet> createState() => _FakeDoorSheetState();
}

class _FakeDoorSheetState extends State<_FakeDoorSheet> {
  late String? _answer = ProfileScope.read(context).fakeDoorAnswers[widget.id];
  late bool _notified = ProfileScope.read(context).fakeDoorNotify.contains(widget.id);
  final _name = TextEditingController();

  bool get _isCompat => widget.id == 'compatibility';

  /// Each door asks its own question (v0.9.4: the pair card used to fall through to "What is the
  /// big thing?", the Planning card's question).
  (String, List<String>) get _ask => switch (widget.id) {
        'pair_deep' => (
            'What would you most like to know about you two?',
            const ['Where we click', 'Where we clash', 'Our best days', 'The pattern over time'],
          ),
        _ => ('What is the big thing?', const ['A move', 'A new job', 'A wedding', 'A signing', 'Something else']),
      };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The answer as an option id for the usage count ("opt2"), never the words or a typed name.
  String get _answerId {
    final i = _ask.$2.indexOf(_answer ?? '');
    return i < 0 ? 'other' : 'opt$i';
  }

  void _count({bool notify = false}) {
    if (!const {'muhurat', 'pair_deep', 'compatibility', 'ask_sitara'}.contains(widget.id)) return;
    Analytics.log('fake_door', {'door': widget.id, 'answer': _answerId, 'notify': notify});
  }

  void _setAnswer(String a) {
    ProfileScope.read(context).update((p) => p.fakeDoorAnswers[widget.id] = a);
    _answer = a;
    _count();
    setState(() => _answer = a);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: AnimatedSize(
          duration: SitaraMotion.calm,
          curve: SitaraMotion.ease,
          child: _answer == null ? _question() : _comingSoon(),
        ),
      ),
    );
  }

  Widget _question() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_isCompat ? 'Whose date should we use?' : _ask.$1, style: SitaraType.display(26)),
          const SizedBox(height: 18),
          if (_isCompat) ...[
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              style: SitaraType.body(17, color: SitaraColors.ink),
              decoration: InputDecoration(
                hintText: 'Their first name',
                hintStyle: SitaraType.body(17, color: SitaraColors.muted),
                filled: true,
                fillColor: SitaraColors.paperDeep.withValues(alpha: 0.6),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 18),
            SitaraButton(
              label: 'Continue',
              onPressed: _name.text.trim().isEmpty ? null : () => _setAnswer('named'),
            ),
          ] else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final o in _ask.$2)
                  ActionChip(
                    label: Text(o, style: SitaraType.body(15, color: SitaraColors.ink)),
                    backgroundColor: SitaraColors.paperDeep.withValues(alpha: 0.6),
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onPressed: () => _setAnswer(o),
                  ),
              ],
            ),
        ],
      );

  Widget _comingSoon() => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The same "COMING SOON" pill as Ask Sitara and the daily note row, and no promise the
          // feature is nearly done: it is phase 2 (6 Dec 2026).
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: SitaraColors.dusk.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text('COMING SOON', style: SitaraType.label(10, color: SitaraColors.dusk)),
          ),
          const SizedBox(height: 10),
          Text(widget.title, style: SitaraType.display(26)),
          const SizedBox(height: 10),
          Text('Want a quiet note when it\'s ready?', style: SitaraType.body(16)),
          const SizedBox(height: 28),
          AnimatedSwitcher(
            duration: SitaraMotion.calm,
            child: _notified
                ? Padding(
                    key: const ValueKey('done'),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('Thank you. We will let you know.', style: SitaraType.display(18, color: SitaraColors.strong)),
                  )
                : SitaraButton(
                    key: const ValueKey('ask'),
                    label: 'Notify me',
                    onPressed: () {
                      ProfileScope.read(context).update((p) => p.fakeDoorNotify.add(widget.id));
                      _count(notify: true);
                      setState(() => _notified = true);
                    },
                  ),
          ),
        ],
      );
}
