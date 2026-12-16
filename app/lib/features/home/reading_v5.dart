import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import 'home_widgets.dart';

/// v0.5.0 reading layout (approved mocks "Sitara daily reading mocks", 2 Dec 2026).
/// Headline knows the time, a line on what the day is about, the day in parts with Now open and
/// past parts folded, at most three areas that moved, one remedy, and a tagged Why.

int _mins(String iso) {
  final c = LocalClock.fromIso(iso);
  return c.hour * 60 + c.minute;
}

/// Minutes since the start of the reading's date; times on the next day count past 24h.
int minutesOnDay(String iso, String date) {
  final m = _mins(iso);
  return iso.startsWith(date) ? m : m + 24 * 60;
}

/// The top block: before the hour, the good hour and a window to leave empty if still ahead;
/// during it, the hour with how much is left; after it, the hour as earlier, and from 5pm when it was, with See tomorrow.
class HoursBlockV5 extends StatelessWidget {
  const HoursBlockV5({
    super.key,
    required this.state,
    required this.best,
    required this.avoid,
    required this.nowMinutes,
    required this.date,
    this.whose = 'Your',
    this.timeKnown = true,
    this.onTomorrow,
  });
  /// before | during | after_day | after. after_day: the good hour has passed but it is not yet 5pm
  /// in the city, so today's hours stay (a Leave empty window may still be ahead); the evening line
  /// takes over at 5pm, like the headline (decided 6 Dec 2026).
  final String state;
  final String whose; // "Your", or "Riya's" on someone else's day
  final bool timeKnown; // without a birth time it is a "good window"
  final VoidCallback? onTomorrow; // "See tomorrow" in the evening opens the Tomorrow tab
  final WindowLine? best;
  final WindowLine? avoid;
  final int nowMinutes;
  final String date;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    // Evening (1.0.1, Hitesh 8 Dec 2026): Today keeps its own hour, in one quiet line, and tomorrow is a
    // tap away. Before, tomorrow's hour sat here in full and repeated the Tomorrow tab.
    if (state == 'after') {
      rows.add(_evening());
    } else {
      if (best != null) {
        rows.add(state == 'after_day'
            ? _row('Good hour, earlier', best!, false)
            : _row('Good hour', best!, true, live: state == 'during'));
      }
      if ((state == 'before' || state == 'after_day') && avoid != null && minutesOnDay(avoid!.window.end, date) > nowMinutes) {
        rows.add(_row('Slow patch', avoid!, false));
      }
    }
    // A day with no good hour never reaches 'after': from 5pm, once nothing is ahead, only the link.
    if (rows.isEmpty && best == null && nowMinutes >= 17 * 60) rows.add(_evening());
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (var i = 0; i < rows.length; i++) ...[if (i > 0) const SizedBox(height: 20), rows[i]],
    ]);
  }

  Widget _evening() => SizedBox(
        width: double.infinity,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (best != null)
            Text('$whose good ${timeKnown ? 'hour' : 'window'} was ${formatSpan(best!.window.start, best!.window.end)}.',
                style: SitaraType.body(15)),
          if (onTomorrow != null)
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTomorrow!();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 24, 11),
                  child: Text('See tomorrow', style: SitaraType.body(15, color: SitaraColors.dusk, weight: FontWeight.w500)),
                ),
              ),
            ),
        ]),
      );

  Widget _row(String label, WindowLine w, bool accent, {bool live = false}) {
    Widget? liveRow;
    if (live) {
      final s = minutesOnDay(w.window.start, date), e = minutesOnDay(w.window.end, date);
      final left = (e - nowMinutes).clamp(0, 24 * 60);
      final done = e > s ? ((nowMinutes - s) / (e - s)).clamp(0.0, 1.0) : 1.0;
      liveRow = Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: SitaraColors.dusk, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: done,
                minHeight: 3,
                backgroundColor: SitaraColors.paperDeep,
                color: SitaraColors.dusk,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text('$left min left', style: SitaraType.body(12.5, color: SitaraColors.muted)),
        ]),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Padding(
            padding: const EdgeInsets.only(top: 7, right: 8),
            child: Text(label, style: SitaraType.body(13.5, color: SitaraColors.muted)),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OneLineTime(formatSpan(w.window.start, w.window.end),
                  style: SitaraType.display(24, color: accent ? SitaraColors.dusk : SitaraColors.ink)),
              if (liveRow != null) liveRow,
              const SizedBox(height: 3),
              Text(w.text, style: SitaraType.body(14.5)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The day in parts. Now is open and shaded, past parts fold to one dimmed line (tap to reopen),
/// future parts show in full.
/// The day in parts. When the engine sends `parts_summary` (morning, afternoon and evening share one
/// label, such as "Even all day"), it is shown once under the section label and the per-part labels
/// are hidden, so the part lines carry the differences (Hitesh's v0.9.0 review, 4 Dec 2026).
class DayPartsV5 extends StatelessWidget {
  const DayPartsV5({super.key, required this.parts, required this.nowMinutes, required this.date, this.summary});
  final List<DayPart> parts;
  final String? summary;
  final int nowMinutes;
  final String date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('The day in parts'),
        const SizedBox(height: 12),
        if (summary != null) ...[
          Text(summary!, style: SitaraType.display(19).copyWith(fontStyle: FontStyle.italic)),
          const SizedBox(height: 4),
        ],
        for (final p in parts) _part(p),
      ],
    );
  }

  Widget _part(DayPart p) {
    final s = minutesOnDay(p.start, date), e = minutesOnDay(p.end, date);
    if (e <= nowMinutes) return _PastPart(part: p, showFeel: summary == null);
    final now = s <= nowMinutes && nowMinutes < e;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
          if (now)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: SitaraColors.ink, borderRadius: BorderRadius.circular(5)),
              child: Text('NOW', style: SitaraType.label(10, color: SitaraColors.paper)),
            ),
          Text(p.name, style: SitaraType.body(14.5, color: SitaraColors.ink, weight: FontWeight.w600)),
          Text(p.range, style: SitaraType.body(12.5, color: SitaraColors.muted)),
        ]),
        if (summary == null) ...[
          const SizedBox(height: 2),
          Text(p.feel, style: SitaraType.display(19).copyWith(fontStyle: FontStyle.italic)),
        ],
        const SizedBox(height: 3),
        Text.rich(TextSpan(children: timeSpans(p.line, SitaraType.body(15)))),
      ],
    );
    if (now) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        decoration: BoxDecoration(color: SitaraColors.paperDeep, borderRadius: BorderRadius.circular(14)),
        child: content,
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: SitaraColors.paperDeep))),
      child: content,
    );
  }
}

class _PastPart extends StatefulWidget {
  const _PastPart({required this.part, this.showFeel = true});
  final DayPart part;
  final bool showFeel;

  @override
  State<_PastPart> createState() => _PastPartState();
}

class _PastPartState extends State<_PastPart> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.part;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _open = !_open);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: SitaraColors.paperDeep))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text(p.name, style: SitaraType.body(13.5, color: SitaraColors.muted, weight: FontWeight.w500)),
              const SizedBox(width: 8),
              Expanded(child: Text(widget.showFeel ? p.feel : '', style: SitaraType.body(13.5, color: SitaraColors.muted))),
              Text('done', style: SitaraType.body(11.5, color: SitaraColors.muted)),
            ]),
            AnimatedSize(
              duration: SitaraMotion.calm,
              curve: SitaraMotion.ease,
              child: _open
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(p.line, style: SitaraType.body(13.5, color: SitaraColors.muted)),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// "What moved today": at most three, a positive one first.
class MovedAreasV5 extends StatelessWidget {
  const MovedAreasV5({super.key, required this.areas, this.personName});
  final List<MovedArea> areas;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    if (areas.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('What moved today'),
        const SizedBox(height: 12),
        for (final a in areas)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: personName != null && a.area == 'feel' ? 'How $personName feels' : a.name,
                      style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w600)),
                  TextSpan(text: '  ·  ', style: SitaraType.body(15, color: SitaraColors.muted)),
                  TextSpan(text: a.word, style: SitaraType.display(16, color: SitaraColors.inkSoft).copyWith(fontStyle: FontStyle.italic)),
                ])),
                const SizedBox(height: 2),
                Text.rich(TextSpan(children: timeSpans(a.text, SitaraType.body(15)))),
              ],
            ),
          ),
      ],
    );
  }
}

/// One remedy, shown open, under a heading that doesn't assume the day is heavy.
/// One small thing (D101, 5 Dec 2026): one easy, free action tied to a planet in today's sky, under
/// "One small thing" with "Suits today's <Planet>" (the planet tappable). Replaces the old remedy
/// card; readings written before 5 Dec still carry remedies and keep using [OneRemedyV5].
class SmallThingV5 extends StatelessWidget {
  const SmallThingV5({super.key, required this.thing, this.day = 0});
  final SmallThing thing;
  /// Which tab it is on (-1 yesterday, 0 today, 1 tomorrow): the planet line follows it (6 Dec 2026,
  /// the Tomorrow tab used to say "Suits today's Moon").
  final int day;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('One small thing', style: SitaraType.display(21)),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: SitaraColors.paperDeep)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlanetText(thing.text, style: SitaraType.body(16, color: SitaraColors.ink)),
              if (thing.planet.isNotEmpty) ...[
                const SizedBox(height: 10),
                PlanetText('Suits ${day > 0 ? 'tomorrow' : day < 0 ? 'yesterday' : 'today'}\'s ${thing.planet}', style: SitaraType.body(13, color: SitaraColors.dusk)),
              ],
              if (thing.why.isNotEmpty) ...[
                const SizedBox(height: 4),
                PlanetText(thing.why, style: SitaraType.body(13, color: SitaraColors.muted)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class OneRemedyV5 extends StatelessWidget {
  const OneRemedyV5({super.key, required this.remedy});
  final Remedy remedy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('A small thing for today', style: SitaraType.display(21)),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: SitaraColors.paperDeep)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(remedy.title, style: SitaraType.display(19)),
              const SizedBox(height: 6),
              PlanetText(remedy.text, style: SitaraType.body(15)),
              const SizedBox(height: 8),
              PlanetText(remedy.why, style: SitaraType.body(13, color: SitaraColors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Why this reading?" content: each line tagged with what it explains, then Based on and Edit.
class WhyTaggedV5 extends StatelessWidget {
  const WhyTaggedV5({
    super.key,
    required this.why,
    required this.sunSign,
    required this.moonSign,
    required this.basedOn,
    required this.onEdit,
    required this.timeKnown,
  });
  final List<TaggedWhy> why;
  final String sunSign;
  final String moonSign;
  final String basedOn;
  final VoidCallback onEdit;
  final bool timeKnown;

  @override
  Widget build(BuildContext context) {
    return WhyContent(
      sunSign: sunSign,
      moonSign: moonSign,
      basedOn: basedOn,
      onEdit: onEdit,
      timeKnown: timeKnown,
      why: [for (final w in why) WhyItem('tag', w.tag.toUpperCase(), w.text)],
      tagged: true,
    );
  }
}
