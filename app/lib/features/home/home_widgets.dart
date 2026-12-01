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

/// The shape of the day, hour by hour across waking hours, with the best hour and the
/// keep-clear window marked underneath. Shown on every day.
class DayShape extends StatelessWidget {
  const DayShape({super.key, required this.segments, this.best, this.avoid});
  final List<Segment> segments;
  final TimeWindow? best;
  final TimeWindow? avoid;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();
    final t0 = DateTime.parse(segments.first.window.start);
    final t1 = DateTime.parse(segments.last.window.end);
    final total = t1.difference(t0).inMinutes.clamp(1, 24 * 60).toDouble();
    double frac(String iso) => (DateTime.parse(iso).difference(t0).inMinutes / total).clamp(0.0, 1.0);
    final used = {for (final s in segments) s.band}.toList()..sort((a, b) => b.index.compareTo(a.index));

    // Axis ticks: start, end, and the round hours in between every 4 hours.
    final ticks = <String>[segments.first.window.start];
    final startClock = LocalClock.fromIso(segments.first.window.start);
    for (var h = (startClock.hour ~/ 4 + 1) * 4; h < 24; h += 4) {
      final iso = '${segments.first.window.start.substring(0, 11)}${h.toString().padLeft(2, '0')}:00'
          '${segments.first.window.start.substring(19)}';
      if (frac(iso) > 0.08 && frac(iso) < 0.92) ticks.add(iso);
    }
    ticks.add(segments.last.window.end);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('The shape of your day'),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          return SizedBox(
            height: 64,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // The bar.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 12,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Row(
                      children: [
                        for (final s in segments)
                          Expanded(
                            flex: DateTime.parse(s.window.end)
                                .difference(DateTime.parse(s.window.start))
                                .inMinutes
                                .clamp(1, 24 * 60),
                            child: Container(color: bandColor(s.band)),
                          ),
                      ],
                    ),
                  ),
                ),
                // Best hour and keep-clear markers under the bar.
                if (best != null) _marker(w, frac(best!.start), frac(best!.end), SitaraColors.strong),
                if (avoid != null) _marker(w, frac(avoid!.start), frac(avoid!.end), SitaraColors.careful),
                // Axis labels.
                for (final t in ticks)
                  Positioned(
                    left: (frac(t) * w - 18).clamp(0.0, w - 40),
                    top: 30,
                    child: Text(LocalClock.fromIso(t).format(),
                        style: SitaraType.body(11.5, color: SitaraColors.muted, height: 1)),
                  ),
              ],
            ),
          );
        }),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final b in used) _legend(bandColor(b), b.label),
            if (best != null) _legend(SitaraColors.strong, 'Best hour', line: true),
            if (avoid != null) _legend(SitaraColors.careful, 'Keep clear', line: true),
          ],
        ),
      ],
    );
  }

  Widget _marker(double w, double a, double b, Color c) => Positioned(
        left: a * w,
        width: ((b - a) * w).clamp(3.0, w),
        top: 17,
        height: 3,
        child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
      );

  Widget _legend(Color c, String label, {bool line = false}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: line ? 12 : 8,
            height: line ? 3 : 8,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(line ? 2 : 4)),
          ),
          const SizedBox(width: 6),
          Text(label, style: SitaraType.body(12, color: SitaraColors.muted, height: 1)),
        ],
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

class AreaList extends StatelessWidget {
  const AreaList({super.key, required this.areas, required this.headlineArea});
  final List<AreaLine> areas;
  final String headlineArea;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Across your day'),
        const SizedBox(height: 8),
        for (final a in areas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: bandColor(a.band), shape: BoxShape.circle),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        areaLabel[a.area] ?? a.area,
                        style: SitaraType.body(16,
                            color: SitaraColors.ink,
                            weight: a.area == headlineArea ? FontWeight.w600 : FontWeight.w400),
                      ),
                      if (a.detail.isNotEmpty)
                        Text(a.detail, style: SitaraType.body(13, color: SitaraColors.muted, height: 1.4)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(a.text, style: SitaraType.body(14.5, color: SitaraColors.inkSoft, weight: FontWeight.w500)),
              ],
            ),
          ),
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
