import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';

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

/// Your day at a glance: one bar, three plain states. Green is a good time, amber is a time to go
/// easy, and the rest is an ordinary time. Shown on every day.
enum _Glance { good, ordinary, easy }

_Glance _glanceOf(Band b) => switch (b) {
      Band.strong || Band.good => _Glance.good,
      Band.steady => _Glance.ordinary,
      Band.careful || Band.rough => _Glance.easy,
    };

Color _glanceColor(_Glance g) => switch (g) {
      _Glance.good => SitaraColors.strong,
      _Glance.ordinary => SitaraColors.paperDeep,
      _Glance.easy => SitaraColors.careful,
    };

class DayShape extends StatelessWidget {
  const DayShape({super.key, required this.segments});
  final List<Segment> segments;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();
    // Merge neighbours that read the same at a glance.
    final runs = <(String, String, _Glance)>[];
    for (final s in segments) {
      final g = _glanceOf(s.band);
      if (runs.isNotEmpty && runs.last.$3 == g) {
        runs[runs.length - 1] = (runs.last.$1, s.window.end, g);
      } else {
        runs.add((s.window.start, s.window.end, g));
      }
    }
    int mins(String a, String b) => DateTime.parse(b).difference(DateTime.parse(a)).inMinutes.clamp(1, 24 * 60);
    // Name only the three longest stretches of each kind, in time order, so the line stays readable.
    List<String> top(_Glance g) {
      final picked = [for (final r in runs) if (r.$3 == g) r]
        ..sort((a, b) => mins(b.$1, b.$2).compareTo(mins(a.$1, a.$2)));
      final kept = picked.take(3).toList()..sort((a, b) => a.$1.compareTo(b.$1));
      return [for (final r in kept) formatSpan(r.$1, r.$2)];
    }

    final good = top(_Glance.good);
    final easy = top(_Glance.easy);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Your day at a glance'),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Row(
            children: [
              for (final r in runs)
                Expanded(flex: mins(r.$1, r.$2), child: Container(height: 14, color: _glanceColor(r.$3))),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(LocalClock.fromIso(runs.first.$1).format(), style: SitaraType.body(12, color: SitaraColors.muted)),
            Text(LocalClock.fromIso(runs.last.$2).format(), style: SitaraType.body(12, color: SitaraColors.muted)),
          ],
        ),
        const SizedBox(height: 14),
        if (good.isNotEmpty) _line(SitaraColors.strong, 'Good time', good),
        if (easy.isNotEmpty) _line(SitaraColors.careful, 'Go easy', easy),
      ],
    );
  }

  Widget _line(Color c, String label, List<String> spans) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6, right: 10),
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
            ),
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '$label  ', style: SitaraType.body(14.5, color: SitaraColors.ink, weight: FontWeight.w600)),
                TextSpan(text: spans.join(', '), style: SitaraType.body(14.5)),
              ])),
            ),
          ],
        ),
      );
}

/// Best hour and keep-clear window. Times are shown exactly as the contract gives them.
class WindowsCard extends StatelessWidget {
  const WindowsCard({super.key, required this.best, required this.avoid, required this.cityName});
  final WindowLine? best;
  final WindowLine? avoid;
  final String cityName;

  @override
  Widget build(BuildContext context) {
    if (best == null && avoid == null) {
      // Polar regions: no sunrise, no windows. A gentle fallback, not an error.
      return Text(
        'There is no clear sunrise in $cityName today, so there are no time windows. Go by how you feel.',
        style: SitaraType.body(15, color: SitaraColors.muted),
      );
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: SitaraColors.paperDeep.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (best != null) _row('Best hour', best!, SitaraColors.strong),
          if (best != null && avoid != null)
            const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider(height: 1, color: SitaraColors.paperDeep)),
          if (avoid != null) _row('Keep clear', avoid!, SitaraColors.careful),
          const SizedBox(height: 14),
          Text('Times for $cityName', style: SitaraType.body(12, color: SitaraColors.muted)),
        ],
      ),
    );
  }

  Widget _row(String label, WindowLine w, Color dot) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 8, right: 12),
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: SitaraType.label(10)),
                const SizedBox(height: 4),
                Text(formatSpan(w.window.start, w.window.end), style: SitaraType.display(22)),
                const SizedBox(height: 4),
                Text(w.text, style: SitaraType.body(15)),
              ],
            ),
          ),
        ],
      );
}

/// Areas split into what is going well and what needs care, plus the ordinary ones in one line.
class AreaList extends StatelessWidget {
  const AreaList({super.key, required this.areas, required this.headlineArea});
  final List<AreaLine> areas;
  final String headlineArea;

  @override
  Widget build(BuildContext context) {
    final good = [for (final a in areas) if (a.band == Band.good || a.band == Band.strong) a];
    final care = [for (final a in areas) if (a.band == Band.careful || a.band == Band.rough) a];
    final usual = [for (final a in areas) if (a.band == Band.steady) a];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (good.isNotEmpty) ...[
          const SectionLabel('Going well today'),
          const SizedBox(height: 6),
          for (final a in good) _row(a, SitaraColors.strong),
          const SizedBox(height: 20),
        ],
        if (care.isNotEmpty) ...[
          const SectionLabel('Take care with'),
          const SizedBox(height: 6),
          for (final a in care) _row(a, SitaraColors.careful),
          const SizedBox(height: 20),
        ],
        if (usual.isNotEmpty) ...[
          const SectionLabel('Business as usual'),
          const SizedBox(height: 10),
          Text(
            usual.length == areas.length
                ? 'Every part of your day looks steady. Nothing needs extra care.'
                : '${usual.map((a) => areaLabel[a.area] ?? a.area).join(', ')}. Nothing unusual here today.',
            style: SitaraType.body(15),
          ),
        ],
      ],
    );
  }

  Widget _row(AreaLine a, Color dot) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8, right: 14),
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${areaLabel[a.area] ?? a.area}: ${a.text.toLowerCase()}',
                      style: SitaraType.body(16,
                          color: SitaraColors.ink, weight: a.area == headlineArea ? FontWeight.w600 : FontWeight.w500)),
                  if (a.detail.isNotEmpty) Text(a.detail, style: SitaraType.body(14.5, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      );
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
  const WhyContent({super.key, required this.sunSign, required this.moonSign, this.risingSign, required this.why});
  final String sunSign;
  final String moonSign;
  final String? risingSign;
  final List<WhyItem> why;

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
            if (risingSign != null) SignChip(kind: 'Rising sign', sign: risingSign!),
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
                Text(w.title, style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(w.text, style: SitaraType.body(15.5)),
              ],
            ),
          ),
      ],
    );
  }
}

class RemedyContent extends StatelessWidget {
  const RemedyContent({super.key, required this.remedies, this.callback});
  final List<Remedy> remedies;
  final String? callback;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                Text(r.planet.toUpperCase(), style: SitaraType.label(10, color: SitaraColors.gold)),
                const SizedBox(height: 6),
                Text(r.title, style: SitaraType.display(20)),
                const SizedBox(height: 8),
                Text(r.text, style: SitaraType.body(15.5)),
                const SizedBox(height: 8),
                Text(r.why, style: SitaraType.body(13.5, color: SitaraColors.muted)),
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

/// "Launching soon, notify me" (D3).
Future<void> showFakeDoorSheet(BuildContext context, {required String id, required String title}) {
  final p = ProfileScope.read(context);
  p.update((p) => p.fakeDoorTaps[id] = (p.fakeDoorTaps[id] ?? 0) + 1);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => _FakeDoorSheet(id: id, title: title),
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
  late bool _done = ProfileScope.read(context).fakeDoorNotify.contains(widget.id);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Launching soon', style: SitaraType.label(11, color: SitaraColors.dusk)),
            const SizedBox(height: 10),
            Text(widget.title, style: SitaraType.display(26)),
            const SizedBox(height: 10),
            Text(
              'We are putting the finishing touches on this. Want a quiet note when it is ready?',
              style: SitaraType.body(16),
            ),
            const SizedBox(height: 28),
            AnimatedSwitcher(
              duration: SitaraMotion.calm,
              child: _done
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
                        setState(() => _done = true);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
