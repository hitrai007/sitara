import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/repository.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../settings/settings_sheet.dart';
import 'details_form.dart';

/// "This day is for": tap the name on home to see your own day or someone else's.
/// Rows: you, people you added, and "Someone else".
Future<void> showDayForSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const _DayForSheet(),
  );
}

class _DayForSheet extends StatelessWidget {
  const _DayForSheet();

  Future<void> _add(BuildContext context) async {
    final p = ProfileScope.read(context);
    final details = await openDetailsForm(
      context,
      title: 'Add someone',
      askName: true,
      showConsent: true,
      saveLabel: 'Show their day',
    );
    if (details == null) return;
    final person = Person(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      name: details.name,
      dob: details.dob,
      timeMode: details.timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown,
      birthTime: details.time,
      birthPlace: details.place,
      personaId: _distinctPersona(p, details),
    );
    p.update((p) {
      p.people.add(person);
      p.activePersonId = person.id;
    });
    if (!context.mounted) return;
    Navigator.of(context).pop();
    // P4: after adding a second person, offer once to protect these readings with an account.
    if (p.people.length >= 2 && !p.protectPromptShown && !p.auth.isLinked) {
      p.update((p) => p.protectPromptShown = true);
      showProtectPrompt(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    Widget row(String title, String? subtitle, bool selected, VoidCallback onTap) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(title, style: SitaraType.body(17, color: SitaraColors.ink, weight: FontWeight.w500)),
          subtitle: subtitle == null ? null : Text(subtitle, style: SitaraType.body(13, color: SitaraColors.muted)),
          trailing: selected ? const Icon(Icons.check_rounded, color: SitaraColors.ink) : null,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text('This day is for', style: SitaraType.display(24)),
            ),
            row(p.name.isEmpty ? 'You' : p.name, 'You', p.activePersonId == null, () {
              p.update((p) => p.activePersonId = null);
              Navigator.of(context).pop();
            }),
            for (final person in p.people)
              row(person.name, null, p.activePersonId == person.id, () {
                p.update((p) => p.activePersonId = person.id);
                Navigator.of(context).pop();
              }),
            const Divider(height: 24, color: SitaraColors.paperDeep),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.add_rounded, color: SitaraColors.dusk),
              title: Text('Someone else', style: SitaraType.body(17, color: SitaraColors.dusk, weight: FontWeight.w500)),
              onTap: () => _add(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mock wiring only: give an added person a different persona from the user's, so their day reads
/// differently in testing. The real app computes their own chart.
String _distinctPersona(ProfileController p, BirthDetails d) {
  final first = MockRepository.personaFor(dob: d.dob, timeKnown: d.timeKnown);
  if (first != p.personaId || !d.timeKnown) return first;
  final pool = MockRepository.personasWithTime;
  return pool[(pool.indexOf(first) + 1) % pool.length];
}

/// A gentle, one-time offer to link an account. Never says "nothing is lost".
Future<void> showProtectPrompt(BuildContext context) {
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
            Text('Keep these readings safe', style: SitaraType.display(24)),
            const SizedBox(height: 10),
            Text(
              'You now follow more than one person. Sign in with Google so their details come with you '
              'if you change phones.',
              style: SitaraType.body(16),
            ),
            const SizedBox(height: 24),
            SitaraButton(label: 'Sign in with Google', onPressed: () => linkGoogleAccount(ctx)),
            const SizedBox(height: 6),
            Center(child: QuietButton(label: 'Not now', onPressed: () => Navigator.of(ctx).pop())),
          ],
        ),
      ),
    ),
  );
}
