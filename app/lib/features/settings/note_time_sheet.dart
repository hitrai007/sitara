import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../services/engine.dart';
import '../../services/local_store.dart';
import '../../services/push.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';

/// "When should your note come?" (4 Dec 2026, mockup design/mockups/daily-note.html, section 2a).
/// A calm wheel in 15 minute steps instead of the stock clock dialog. The time is in the profile
/// city, like every time in Sitara, so a traveller's phone clock never shifts it.
Future<void> showNoteTimeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    isScrollControlled: true, // tall enough for the sample, the wheel and Pause on small phones
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const NoteTimeSheet(),
  );
}

/// Every quarter hour of the day, as minutes after midnight.
final noteSlots = [for (var m = 0; m < 24 * 60; m += 15) m];

String noteTimeLabel(int minutes) => LocalClock(minutes ~/ 60, minutes % 60).format();

/// Used when the phone has no reading for today yet.
const sampleNoteFallback = 'An ordinary day. 8:22am is a good hour for getting moving on something.';

/// Today's real note line when the phone has today's reading, else the fixed example. Shows people
/// exactly what the daily note is (Hitesh's v0.9.4 review: "what is a daily note?").
String sampleNoteText() {
  final e = Engine.instance;
  if (e == null || e.readings.isEmpty) return sampleNoteFallback;
  try {
    final line = e.readings[e.cityToday()]?['notification'];
    return line is String && line.isNotEmpty ? line : sampleNoteFallback;
  } catch (_) {
    return sampleNoteFallback;
  }
}

/// What a "When my good hour starts" note says (1.0.5): today's "you're in your good hour now" line
/// when the phone has today's reading, else a plain example. The server sends exactly this line.
String sampleHourNoteText() {
  const fallback = "You're in your good hour now, until 10:10am.";
  final e = Engine.instance;
  if (e == null || e.readings.isEmpty) return fallback;
  try {
    final line = e.readings[e.cityToday()]?['home']?['during'];
    return line is String && line.isNotEmpty ? line : fallback;
  } catch (_) {
    return fallback;
  }
}

/// The home nudge card's sample (v0.9.6, Hitesh's v0.9.5 review): a preview of TOMORROW's note, so
/// the card shows something new instead of repeating the reading just read. Reads tomorrow's good
/// hour from tomorrow's reading when the phone has it, else from today's reading (`home.tomorrow`).
/// Falls back to today's note line, then the fixed example.
String tomorrowNoteText() {
  final e = Engine.instance;
  if (e == null || e.readings.isEmpty) return sampleNoteFallback;
  try {
    Map? hour;
    final next = e.readings[e.cityTomorrow()];
    final nextHome = next?['home'];
    if (nextHome is Map && nextHome['window_lines'] is Map) hour = nextHome['window_lines']['best'] as Map?;
    final home = e.readings[e.cityToday()]?['home'];
    if (hour == null && home is Map && home['tomorrow'] is Map) hour = home['tomorrow'] as Map;
    final start = hour?['start'];
    if (start is String && start.isNotEmpty) {
      final text = hour?['text'];
      final use = text is String && text.isNotEmpty ? ' $text' : '';
      return "Tomorrow's good hour is ${LocalClock.fromIso(start).format()}.$use";
    }
  } catch (_) {}
  return sampleNoteText();
}

/// The city's first name ("Dehradun" from "Dehradun, Uttarakhand, India").
String? shortCity(String? name) => name?.split(',').first.trim();

/// A small picture of the note as it lands on the phone: the S-with-bindu notification icon,
/// "Sitara", the time, and the line. `dark` for the ink ask card on home.
class NotePreview extends StatelessWidget {
  const NotePreview({super.key, required this.text, required this.time, this.dark = false});
  final String text;
  final String time;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? SitaraColors.paper : SitaraColors.ink;
    final soft = dark ? SitaraColors.paper.withValues(alpha: 0.6) : SitaraColors.muted;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: dark ? SitaraColors.paper.withValues(alpha: 0.1) : const Color(0xFFEDE7DE),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 30,
          height: 30,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: SitaraColors.paper, borderRadius: BorderRadius.circular(8)),
          child: Image.asset('assets/brand/note_icon.png', color: SitaraColors.ink, semanticLabel: 'Sitara'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Sitara', style: SitaraType.body(12, color: fg, weight: FontWeight.w600)),
              const Spacer(),
              Text(time, style: SitaraType.body(11.5, color: soft)),
            ]),
            const SizedBox(height: 2),
            Text(text, style: SitaraType.body(13.5, color: fg)),
          ]),
        ),
      ]),
    );
  }
}

class NoteTimeSheet extends StatefulWidget {
  const NoteTimeSheet({super.key});

  @override
  State<NoteTimeSheet> createState() => _NoteTimeSheetState();
}

class _NoteTimeSheetState extends State<NoteTimeSheet> {
  late int _index;
  late final FixedExtentScrollController _wheel;

  /// "When my good hour starts" (1.0.5) instead of a fixed time.
  bool _hour = LocalStore.instance.noteMode == 'hour';

  @override
  void initState() {
    super.initState();
    final m = LocalStore.instance.dailyNoteMinutes;
    _index = noteSlots.indexOf(m - m % 15);
    if (_index < 0) _index = 28; // 7am
    _wheel = FixedExtentScrollController(initialItem: _index);
  }

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.read(context);
    final city = shortCity(p.currentPlace?.name);
    final paused = Push.instance?.state == NoteState.paused;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your daily note', style: SitaraType.display(24)),
            const SizedBox(height: 8),
            Text(
              'Once a day, a short note with your good hour, so you know when the day is easiest. '
              'It looks like this:',
              style: SitaraType.body(14, color: SitaraColors.inkSoft),
            ),
            const SizedBox(height: 12),
            NotePreview(
                text: _hour ? sampleHourNoteText() : sampleNoteText(),
                time: _hour ? 'now' : noteTimeLabel(noteSlots[_index])),
            const SizedBox(height: 16),
            Text('When should it come?', style: SitaraType.body(14, color: SitaraColors.ink, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            _Choice(
              label: 'When my good hour starts',
              note: 'Each day at a different time. Before 7am or after 9pm, it comes at 7am.',
              selected: _hour,
              onTap: () => setState(() => _hour = true),
            ),
            const SizedBox(height: 8),
            _Choice(
              label: 'At a time I pick',
              note: city != null ? 'The same time every day, $city time.' : 'The same time every day.',
              selected: !_hour,
              onTap: () => setState(() => _hour = false),
            ),
            if (!_hour) SizedBox(
              height: 156, // three rows, so the sheet fits small phones
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // The two hairlines around the chosen time.
                  IgnorePointer(
                    child: Container(
                      height: 52,
                      decoration: const BoxDecoration(
                        border: Border.symmetric(horizontal: BorderSide(color: Color(0xFFDDD5C9))),
                      ),
                    ),
                  ),
                  ListWheelScrollView.useDelegate(
                    controller: _wheel,
                    itemExtent: 52,
                    diameterRatio: 2.2,
                    perspective: 0.002,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _index = i);
                    },
                    childDelegate: ListWheelChildLoopingListDelegate(
                      children: [
                        for (var i = 0; i < noteSlots.length; i++)
                          Center(
                            child: Text(
                              noteTimeLabel(noteSlots[i]),
                              style: SitaraType.display(i == _index ? 30 : 20,
                                  color: i == _index ? SitaraColors.ink : SitaraColors.muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SitaraButton(
                label: 'Save',
                onPressed: () async {
                  final nav = Navigator.of(context);
                  if (_hour) {
                    await Push.instance?.setGoodHour();
                    if (!LocalStore.instance.noteOn) LocalStore.instance.noteMode = 'hour';
                  } else {
                    await Push.instance?.setMinutes(noteSlots[_index]);
                    if (!LocalStore.instance.noteOn) {
                      LocalStore.instance.dailyNoteMinutes = noteSlots[_index];
                      LocalStore.instance.noteMode = 'time';
                    }
                  }
                  if (paused) await Push.instance?.setPaused(false);
                  nav.pop();
                },
              ),
            ),
            if (Push.instance != null && LocalStore.instance.noteOn)
              Center(
                child: QuietButton(
                  label: paused ? 'Keep it paused' : 'Pause daily notes',
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    await Push.instance?.setPaused(true);
                    nav.pop();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One of the two "When should it come?" choices (1.0.5): a bordered row, ink when chosen.
class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.note, required this.selected, required this.onTap});
  final String label;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: SitaraMotion.quick,
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? SitaraColors.ink : const Color(0xFFDDD5C9), width: selected ? 1.4 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(note, style: SitaraType.body(12.5, color: SitaraColors.muted)),
          ]),
        ),
      ),
    );
  }
}
