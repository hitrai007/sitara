import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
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
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const NoteTimeSheet(),
  );
}

/// Every quarter hour of the day, as minutes after midnight.
final noteSlots = [for (var m = 0; m < 24 * 60; m += 15) m];

String noteTimeLabel(int minutes) => LocalClock(minutes ~/ 60, minutes % 60).format();

class NoteTimeSheet extends StatefulWidget {
  const NoteTimeSheet({super.key});

  @override
  State<NoteTimeSheet> createState() => _NoteTimeSheetState();
}

class _NoteTimeSheetState extends State<NoteTimeSheet> {
  late int _index;
  late final FixedExtentScrollController _wheel;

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
    final city = p.currentPlace?.name;
    final paused = Push.instance?.state == NoteState.paused;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('When should your note come?', style: SitaraType.display(24)),
            const SizedBox(height: 8),
            Text(
              '${city == null ? '' : '$city time. '}Your good hour can be any time of day, and the note always says when.',
              style: SitaraType.body(14, color: SitaraColors.inkSoft),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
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
                  await Push.instance?.setMinutes(noteSlots[_index]);
                  if (paused) await Push.instance?.setPaused(false);
                  if (!LocalStore.instance.noteOn) LocalStore.instance.dailyNoteMinutes = noteSlots[_index];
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
