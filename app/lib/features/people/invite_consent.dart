import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/invites.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import 'friend_screen.dart';

/// Writes shared details (from the server) onto a person on this phone.
void applyDetails(Person f, String name, Map<String, dynamic> d) {
  f.name = name.isEmpty ? f.name : name;
  if (d['dob'] != null) f.dob = DateTime.parse(d['dob'] as String);
  f.timeMode = BirthTimeMode.values.byName(d['timeMode'] as String? ?? 'unknown');
  final t = d['time'] as int?;
  f.birthTime = t == null ? null : TimeOfDay(hour: t ~/ 60, minute: t % 60);
  if (d['birthPlace'] != null) f.birthPlace = Place.fromJson((d['birthPlace'] as Map).cast<String, dynamic>());
  if (d['currentPlace'] != null) f.currentPlace = Place.fromJson((d['currentPlace'] as Map).cast<String, dynamic>());
  final sent = d['personaId'] as String?;
  f.personaId = sent != null && sent != 'me' ? sent : MockRepository.personaFor(dob: f.dob, timeKnown: f.timeMode != BirthTimeMode.unknown);
}

/// The person already on this phone that a joined link [l] is about, when the link itself is new to
/// the phone (1.0.5): the same first name (any case, spaces trimmed) and the same birth date. This is
/// a friend who reinstalled Sitara and joined again from a new link; without it they were listed twice.
Person? sameFriend(List<Person> people, Map<String, dynamic> l) {
  String norm(String? s) => (s ?? '').trim().toLowerCase();
  final name = norm(l['invitee_name'] as String?);
  final dob = DateTime.tryParse(((l['invitee_details'] as Map?)?['dob'] as String?) ?? '');
  if (name.isEmpty || dob == null) return null;
  for (final f in people) {
    if (norm(f.name) == name && f.dob.year == dob.year && f.dob.month == dob.month && f.dob.day == dob.day) {
      return f;
    }
  }
  return null;
}

/// Whether link [a] was joined after link [b] (their `joined_at`). The newest link wins, so an older
/// link of the same friend (their account before a reinstall) never takes them back.
bool joinedLater(Map<String, dynamic> a, Map<String, dynamic>? b) {
  if (b == null) return true;
  final ta = DateTime.tryParse(a['joined_at'] as String? ?? '');
  final tb = DateTime.tryParse(b['joined_at'] as String? ?? '');
  if (ta == null || tb == null) return ta != null;
  return ta.isAfter(tb);
}

/// The invited friend, after onboarding: "Share your good hours with Hitesh?" Asked once.
Future<void> showInviteConsent(BuildContext context, String code, String from) async {
  final yes = await showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('FROM ${from.toUpperCase()}', style: SitaraType.label(11, color: SitaraColors.dusk)),
          const SizedBox(height: 10),
          Text('Share your hours with $from?', style: SitaraType.display(26)),
          const SizedBox(height: 10),
          // Since 6 Dec 2026 the birth time is never sent to the inviter: only your birth date and
          // place (so $from can see your day) and the hour you share, worked out on the server.
          // 1.0.3: "your hour and your day together" (was "the hour you share each day"): the day
          // together and its lines are worked out from both charts, so the line says so. The server
          // gives the richer view only to links accepted with this wording (`consent: 2` below).
          Text(
            '$from will see your hour and your day together. $from won\'t see your birth time. '
            'You can remove the link anytime.',
            style: SitaraType.body(15),
          ),
          const SizedBox(height: 24),
          SitaraButton(label: 'Yes, share', onPressed: () => Navigator.of(ctx).pop(true)),
          const SizedBox(height: 6),
          Center(child: QuietButton(label: 'Not now', onPressed: () => Navigator.of(ctx).pop(false))),
        ]),
      ),
    ),
  );
  if (yes != true || !context.mounted) return;
  final p = ProfileScope.read(context);
  final ok = await InviteService.accept(code, p.name, joinerDetails(p));
  final inv = await InviteService.get(code);
  if (!context.mounted) return;
  if (!ok || inv == null) {
    // Nothing retries in the background, so say so plainly instead of pretending it saved.
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SitaraColors.ink,
      content: Text("Couldn't connect just now. Open $from's link again in a bit.",
          style: SitaraType.body(14, color: SitaraColors.paper)),
    ));
    return;
  }
  // Two-way: the inviter appears in this person's list as joined.
  final f = Person(
    id: 'p${DateTime.now().microsecondsSinceEpoch}',
    name: inv.name,
    dob: DateTime(1995, 1, 15),
    timeMode: BirthTimeMode.unknown,
    personaId: MockRepository.personasWithTime.last,
    joined: true,
    inviteCode: code,
  );
  applyDetails(f, inv.name, inv.details);
  p.update((p) => p.addPerson(f));
  p.prefilledBy = null;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: SitaraColors.ink,
    content: Text('Done. You and ${f.name} can now see your shared hours.',
        style: SitaraType.body(14, color: SitaraColors.paper)),
  ));
}

/// What a person who joins from an invite shares with the inviter (6 Dec 2026): birth date, birth
/// place and city, never the birth time ("Hitesh won't see your birth time"). The exact hour you
/// share is worked out on the server from your own saved chart (`person` with `link`).
Map<String, dynamic> joinerDetails(ProfileController p) => {
      ...inviterDetails(p),
      'timeMode': BirthTimeMode.unknown.name,
      'time': null,
      // Which consent line the person said yes to (1.0.3): 2 = "your hour and your day together".
      // Missing (1.0.2 and older) = the hour only; the `person` function checks it.
      'consent': 2,
    };
