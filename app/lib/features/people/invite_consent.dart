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
          Text('$from added you', style: SitaraType.label(11, color: SitaraColors.dusk)),
          const SizedBox(height: 10),
          Text('Share your good hours with $from?', style: SitaraType.display(26)),
          const SizedBox(height: 10),
          Text(
            '$from will see the hours you share each day. Your birth details go to $from only, '
            'and you can remove them anytime.',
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
  final ok = await InviteService.accept(code, p.name, inviterDetails(p));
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
    name: inv?.name ?? from,
    dob: DateTime(1995, 1, 15),
    timeMode: BirthTimeMode.unknown,
    personaId: MockRepository.personasWithTime.last,
    joined: true,
    inviteCode: code,
  );
  applyDetails(f, inv.name, inv.details);
  p.update((p) => p.people.add(f));
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: SitaraColors.ink,
    content: Text('Done. You and ${f.name} can now see your shared hours.',
        style: SitaraType.body(14, color: SitaraColors.paper)),
  ));
}
