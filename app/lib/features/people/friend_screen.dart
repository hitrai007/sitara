import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/pairs.dart';
import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/invites.dart';
import '../../services/engine.dart';
import '../../services/person_days.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/starfield.dart';
import '../home/home_screen.dart' show cityMinutesNow;
import '../home/home_widgets.dart';
import '../home/reading_v5.dart' show minutesOnDay;

/// "You and Riya" (v0.7.0 friend loop). Shown right after adding someone, and from the friend list.
/// Before they join it speaks broadly ("an easier evening for you both"); their birth time, which
/// comes when they join from your link, is what unlocks the exact shared hour.
class FriendScreen extends StatefulWidget {
  const FriendScreen({super.key, required this.personId});
  final String personId;

  @override
  State<FriendScreen> createState() => _FriendScreenState();
}

/// What the two of you share today: from the engine's `person` function, or the preview data.
class SharedDay {
  SharedDay({required this.part, required this.hour, required this.friendMoon, required this.friendMoonSure});
  final String? part; // "evening"
  final String? hour; // ISO start of the shared good hour (only when the friend's time is known)
  final String friendMoon;
  final bool friendMoonSure;

  /// Headline when there is no exact hour. Late in the day nothing shared may be left.
  String get partLine => part == null ? 'Most of today is done. Check back tomorrow.' : 'An easier $part for you both.';
}

Future<SharedDay?> sharedDayFor(ProfileController p, Person f) async {
  // Real engine (v0.9.4): the `person` function returns the hours you share, from both charts.
  if (Engine.servesSelf(p)) {
    final days = await PersonDays.of(f, fallbackCity: p.currentPlace);
    if (days == null) return null;
    final today = days.shared(0);
    final now = DateTime.now();
    bool ahead(String iso) => DateTime.parse(iso).isAfter(now);
    final parts = ((today?['parts'] as List?) ?? const []).cast<Map>();
    final easy = parts.where((x) => x['easy'] == true && ahead(x['end'] as String)).firstOrNull;
    final hour = (today?['hour'] as Map?)?.cast<String, dynamic>();
    final natal = days.natal;
    return SharedDay(
      part: easy?['id'] as String?,
      hour: hour != null && ahead(hour['end'] as String) ? hour['start'] as String : null,
      friendMoon: natal.moonSign ?? natal.moonSignOptions?.first ?? '',
      friendMoonSure: natal.moonSign != null && !natal.moonIsAmbiguous,
    );
  }
  try {
    final date = Engine.servesSelf(p) ? Engine.instance!.cityToday() : p.mockDate ?? MockRepository.mockDateFor(DateTime.now());
    final myId = p.personaId ?? MockRepository.personasWithTime.first;
    final mine = await p.repo.reading(myId, date);
    final daily = await p.repo.dailyContext(myId, date);
    // Only what is still ahead today: never "an easier morning" once the morning is done.
    final now = daily.sunrise == null ? 9 * 60 : cityMinutesNow(daily.sunrise!, debugOverride: p.debugMinutes);
    bool ahead(String endIso) => minutesOnDay(endIso, date) > now;
    final theirs = await p.repo.reading(f.personaId, date);
    final natal = await p.repo.natalChart(f.personaId);
    String? part;
    for (final id in const ['evening', 'afternoon', 'morning']) {
      final a = mine.v5?.parts.where((x) => x.id == id).firstOrNull;
      final b = theirs.v5?.parts.where((x) => x.id == id).firstOrNull;
      if (a != null && b != null && ahead(a.end) && !a.hard && !b.hard) {
        part = id;
        break;
      }
    }
    final exact = f.joined || f.timeKnown();
    return SharedDay(
      part: part,
      hour: exact && mine.best != null && ahead(mine.best!.window.end) ? mine.best!.window.start : null,
      friendMoon: natal.moonSign ?? natal.moonSignOptions?.first ?? 'Leo',
      friendMoonSure: !(natal.moonIsAmbiguous || !f.timeKnown()),
    );
  } catch (_) {
    return null;
  }
}

class _FriendScreenState extends State<FriendScreen> {
  Future<SharedDay?>? _shared;

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final f = p.people.where((x) => x.id == widget.personId).firstOrNull;
    if (f == null) return const Scaffold(body: SizedBox.shrink());
    _shared ??= sharedDayFor(p, f);
    final myMoon = p.moonSign ?? 'Leo';
    return Scaffold(
      body: Stack(children: [
        const Positioned(top: 0, left: 0, right: 0, height: 300,
            child: Starfield(color: SitaraColors.dusk, density: 0.2, seed: 41)),
        SafeArea(
          child: FutureBuilder<SharedDay?>(
            future: _shared,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: ConvergingDots());
              final s = snap.data!;
              final exact = s.hour != null;
              return ListView(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: SitaraColors.muted),
                      tooltip: 'Back',
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(f.joined ? 'JOINED' : 'ADDED BY YOU', style: SitaraType.label(11)),
                  const SizedBox(height: 10),
                  Text('You and ${f.name}', style: SitaraType.display(36)),
                  const SizedBox(height: 18),
                  Text(pairLine(myMoon, s.friendMoon), style: SitaraType.body(17, color: SitaraColors.inkSoft)),
                  const SizedBox(height: 22),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    SignChip(kind: 'Your Moon sign', sign: myMoon),
                    if (s.friendMoon.isNotEmpty) SignChip(kind: "${f.name}'s Moon sign", sign: s.friendMoonSure ? s.friendMoon : 'likely ${s.friendMoon}'),
                  ]),
                  const SizedBox(height: 34),
                  const SectionLabel('Today, together'),
                  const SizedBox(height: 10),
                  if (exact)
                    Text.rich(TextSpan(children: timeSpans(
                      'You both have a good hour at ${LocalClock.fromIso(s.hour!).format()}. Good time to call.',
                      SitaraType.display(24),
                    )))
                  else ...[
                    Text(s.partLine, style: SitaraType.display(24)),
                    // Ask only while their birth time is missing; once they joined there is nothing to ask.
                    if (!f.joined && !f.timeKnown()) ...[
                      const SizedBox(height: 14),
                      Text("With ${f.name}'s birth time, Sitara can find the exact hour you share today.",
                          style: SitaraType.body(15, color: SitaraColors.muted)),
                      const SizedBox(height: 14),
                      SitaraButton(label: 'Ask ${f.name}', onPressed: () => askFriend(context, f, s)),
                    ],
                  ],
                  const SizedBox(height: 14),
                  Center(
                    child: QuietButton(
                      label: "See ${f.name}'s day",
                      color: SitaraColors.dusk,
                      onPressed: () {
                        p.update((p) {
                          p.activePersonId = f.id;
                          p.getSitaraVisibleNow = null;
                        });
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                  const SizedBox(height: 30),
                  // Paid feature, fake door without a price (D3).
                  FakeDoorTile(
                    id: 'pair_deep',
                    title: 'How you two really are together',
                    subtitle: 'Where you click, where you clash, your best days this month, and the pattern over a year.',
                    onTap: (id, title) => showFakeDoorSheet(context, id: id, title: title),
                  ),
                  const SizedBox(height: 28),
                  if (!f.joined)
                    Text("Only you can see this. ${f.name} isn't told unless you send the link.",
                        style: SitaraType.body(12.5, color: SitaraColors.muted)),
                ],
              );
            },
          ),
        ),
      ]),
    );
  }
}

/// Opens WhatsApp with a message the user can edit before sending. Never sends on its own.
Future<void> askFriend(BuildContext context, Person f, SharedDay? s) async {
  final p = ProfileScope.read(context);
  final code = f.inviteCode ?? InviteService.newCode();
  if (f.inviteCode == null) p.update((_) => f.inviteCode = code);
  // Your name and details go with the invite, so the friend sees your shared hours when they join.
  // Sent on every tap, so an invite made while offline still reaches the server later.
  await InviteService.create(code, p.name, inviterDetails(p));
  final link = InviteService.shareLink(code, p.name);
  final opener = s?.part != null
      ? 'Apparently we both have an easier ${s!.part} today \u{1F604}'
      : 'Sitara can find the hours we both have easy \u{1F604}';
  final text = "$opener Get Sitara and add your birth time, it'll show the exact hour: $link";
  final wa = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(text)}');
  final ok = await canLaunchUrl(wa) && await launchUrl(wa);
  if (!ok) await launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
}

/// The inviter's own details, stored with the invite (consented by sending it).
Map<String, dynamic> inviterDetails(ProfileController p) => {
      'dob': p.dob?.toIso8601String(),
      'timeMode': p.timeMode.name,
      'time': p.birthTime == null ? null : p.birthTime!.hour * 60 + p.birthTime!.minute,
      'birthPlace': p.birthPlace?.toJson(),
      'currentPlace': p.currentPlace?.toJson(),
      // A friend's phone shows the inviter on preview data until the pair function exists (D62),
      // so never send the real-engine id.
      'personaId': p.personaId != Engine.me
          ? p.personaId
          : p.dob == null
              ? MockRepository.personasWithTime.last
              : MockRepository.personaFor(dob: p.dob!, timeKnown: p.timeKnown),
    };
