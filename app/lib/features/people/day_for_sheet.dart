import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/repository.dart';
import '../../services/engine.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../settings/settings_sheet.dart';
import 'details_form.dart';
import 'friend_screen.dart';
import '../../services/invites.dart';
import '../../services/analytics.dart';

/// The People sheet, titled "Your people" (was "This day is for" until 1.0.5): tap the name on home to see your own day or someone else's.
/// Rows: you, people you added, and "Someone else".
Future<void> showDayForSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => SheetClose(child: _DayForSheet(host: context)),
  );
}

class _DayForSheet extends StatelessWidget {
  const _DayForSheet({required this.host});
  final BuildContext host; // the home screen, which outlives this sheet

  Future<void> _add(BuildContext context) async {
    final p = ProfileScope.read(context);
    final details = await openDetailsForm(
      context,
      title: 'Add someone close',
      askName: true,
      showConsent: true,
      saveLabel: 'See you two',
      friendMode: true,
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
      currentPlace: details.currentPlace,
    );
    p.update((p) => p.addPerson(person));
    Analytics.log('person_added', {'time': details.timeKnown ? 'exact' : 'unknown'});
    logPeopleCount(p);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    // Straight to "You and Riya" (v0.7.0).
    Navigator.of(host).push(calmRoute(FriendScreen(personId: person.id), duration: SitaraMotion.calm));
    // P4: after adding a second person, offer once to protect these readings with an account.
    // Hidden until Google sign-in returns in phase 2 (Hitesh, 5 Dec 2026).
    if (kGoogleSignIn && p.people.length >= 2 && !p.protectPromptShown && !p.auth.isLinked) {
      p.update((p) => p.protectPromptShown = true);
      showProtectPrompt(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    // Tap a row to switch the day; "Edit" on the right changes that person's details (2 Dec 2026).
    Widget row(String title, String? subtitle, bool selected, VoidCallback onTap, Person? person) => ListTile(
          leading: person == null
              ? null
              : CircleAvatar(
                  radius: 16,
                  backgroundColor: person.joined ? SitaraColors.dusk : SitaraColors.paperDeep,
                  child: Text(person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
                      style: SitaraType.body(14, color: person.joined ? SitaraColors.paper : SitaraColors.inkSoft)),
                ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Row(
            children: [
              Flexible(
                child: Text(title, style: SitaraType.body(17, color: SitaraColors.ink, weight: FontWeight.w500)),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_rounded, size: 18, color: SitaraColors.ink),
              ],
            ],
          ),
          subtitle: subtitle == null ? null : Text(subtitle, style: SitaraType.body(13, color: SitaraColors.muted)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            QuietButton(
              label: 'Edit',
              color: SitaraColors.dusk,
              onPressed: () {
                Navigator.of(context).pop();
                editDetailsFor(host, person);
              },
            ),
            if (person != null)
              IconButton(
                tooltip: 'Remove ${person.name}',
                icon: const Icon(Icons.close_rounded, size: 18, color: SitaraColors.muted),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  final code = person.inviteCode;
                  p.update((p) {
                    p.people.removeWhere((x) => x.id == person.id);
                    if (p.activePersonId == person.id) p.activePersonId = null;
                  });
                  if (code != null) InviteService.forget(code);
                  Analytics.log('person_removed');
                  logPeopleCount(p);
                },
              ),
          ]),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text('Your people', style: SitaraType.display(24)),
            ),
            if (p.people.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text('Tap a friend to see you two. Edit or remove anytime.',
                    style: SitaraType.body(13, color: SitaraColors.muted)),
              ),
            row(p.name.isEmpty ? 'You' : p.name, 'You', p.activePersonId == null, () {
              p.update((p) {
                p.activePersonId = null;
                p.getSitaraVisibleNow = null;
              });
              Navigator.of(context).pop();
            }, null),
            for (final person in p.people)
              row(person.name, person.joined ? 'Joined' : 'Added by you, only on this phone',
                  p.activePersonId == person.id, () {
                Navigator.of(context).pop();
                Navigator.of(host).push(calmRoute(FriendScreen(personId: person.id), duration: SitaraMotion.calm));
              }, person),
            // Who shows in the people space after your reading (6 Dec 2026). Up to two switches on;
            // the helper line appears only once there are three or more people to choose from.
            if (p.people.isNotEmpty) ...[
              const Divider(height: 24, color: SitaraColors.paperDeep),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 2),
                child: Text('Shown on your Today screen', style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w600)),
              ),
              if (p.people.length >= 3)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text('Pick up to two people. Their shared hours appear under your reading.',
                      style: SitaraType.body(13, color: SitaraColors.muted)),
                ),
              for (final person in p.people)
                SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  dense: true,
                  activeTrackColor: SitaraColors.dusk,
                  title: Text(person.name, style: SitaraType.body(16, color: SitaraColors.ink)),
                  value: person.showOnToday,
                  // A third switch stays off until one of the two is turned off.
                  onChanged: !person.showOnToday && p.onToday.length >= 2
                      ? null
                      : (on) {
                          HapticFeedback.selectionClick();
                          p.update((_) => person.showOnToday = on);
                          Analytics.log('person_today', {'on': on});
                          logPeopleCount(p);
                        },
                ),
            ],
            const Divider(height: 24, color: SitaraColors.paperDeep),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.add_rounded, color: SitaraColors.dusk),
              title: Text('Add someone close', style: SitaraType.body(17, color: SitaraColors.dusk, weight: FontWeight.w500)),
              subtitle: Text('Partner, family or a friend', style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: () => _add(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Counts only, never who: how many people are added, how many with a birth time, how many on Today.
void logPeopleCount(ProfileController p) => Analytics.log('people_count', {
      'count': p.people.length.clamp(0, 50),
      'with_time': p.people.where((f) => f.timeKnown() || f.joined).length.clamp(0, 50),
      'on_today': p.onToday.length,
    });

/// Edit the details a reading is built on, for you (`person` null) or someone you added.
Future<void> editDetailsFor(BuildContext context, Person? person) async {
  final p = ProfileScope.read(context);
  final details = await openDetailsForm(
    context,
    title: person == null ? 'Your details' : '${person.name}\'s details',
    askName: person != null,
    initial: person == null
        ? BirthDetails(
            name: p.name,
            dob: p.dob ?? DateTime(1995, 1, 15),
            timeKnown: p.timeKnown,
            time: p.birthTime,
            place: p.birthPlace)
        : BirthDetails(
            name: person.name,
            dob: person.dob,
            timeKnown: person.timeKnown(),
            time: person.birthTime,
            place: person.birthPlace),
  );
  if (details == null || !context.mounted) return;
  p.update((p) {
    final persona = MockRepository.personaFor(dob: details.dob, timeKnown: details.timeKnown);
    if (person == null) {
      p.dob = details.dob;
      p.timeMode = details.timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown;
      p.birthTime = details.time;
      p.birthPlace = details.place;
      p.personaId = Engine.servesSelf(p) ? Engine.me : persona;
      p.moonSign = null;
    } else {
      person
        ..name = details.name.isEmpty ? person.name : details.name
        ..dob = details.dob
        ..timeMode = details.timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown
        ..birthTime = details.time
        ..birthPlace = details.place
        ..personaId = persona;
    }
  });
  // Real engine: the server rewrites the day from the new details; home shows "Writing your day".
  final rewrite = person == null && Engine.servesSelf(p);
  if (rewrite) unawaited(Engine.instance!.resync(p));
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: SitaraColors.ink,
    content: Text(rewrite ? 'Saved. Sitara is writing your day again.' : 'Your reading has been updated.', style: SitaraType.body(14, color: SitaraColors.paper)),
  ));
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
