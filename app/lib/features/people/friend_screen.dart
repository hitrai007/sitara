import 'package:flutter/material.dart';

import '../../content/pairs.dart';
import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/analytics.dart';
import '../../services/engine.dart';
import '../../services/person_days.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/starfield.dart';
import '../home/home_screen.dart' show cityMinutesNow;
import '../home/home_widgets.dart';
import '../home/reading_v5.dart' show minutesOnDay;
import 'invite_compose.dart';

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
  SharedDay(
      {required this.part,
      required this.hour,
      this.hourEnd,
      required this.friendMoon,
      required this.friendMoonSure,
      this.myNatal});
  final NatalChart? myNatal; // your own chart, for your Moon sign when the profile holds none
  final String? part; // "evening"
  final String? hour; // ISO start of the shared good hour (only when the friend's time is known)
  final String? hourEnd; // ISO end of that hour
  final String friendMoon;
  final bool friendMoonSure;

  /// Headline when there is no exact hour. Late in the day nothing shared may be left.
  String get partLine => part == null ? 'Most of today is done. Check back tomorrow.' : 'An easier $part for you both.';
}

/// Your Moon sign for "You and Riya": the one you picked or were shown, else the one in your chart,
/// else the first of two possible signs (not sure), else none. Before 1.0.0 a profile without one
/// (after editing your details, or with an unknown birth time) showed "Leo" for everybody.
({String sign, bool sure}) myMoonSign(String? picked, NatalChart? natal) {
  final known = picked ?? natal?.moonSign;
  if (known != null && known.isNotEmpty) return (sign: known, sure: true);
  return (sign: natal?.moonSignOptions?.firstOrNull ?? '', sure: false);
}

Future<SharedDay?> sharedDayFor(ProfileController p, Person f) async {
  // Real engine (v0.9.4): the `person` function returns the hours you share, from both charts.
  if (Engine.servesSelf(p)) {
    final days = await PersonDays.of(f, fallbackCity: p.currentPlace);
    if (days == null) {
      debugPrint('Sitara you-two: no days (offline, server error, or no place to work from)');
      return null;
    }
    final today = days.shared(0);
    final now = DateTime.now();
    bool ahead(String iso) => DateTime.parse(iso).isAfter(now);
    final parts = ((today?['parts'] as List?) ?? const []).cast<Map>();
    final easy = parts.where((x) => x['easy'] == true && ahead(x['end'] as String)).firstOrNull;
    final hour = (today?['hour'] as Map?)?.cast<String, dynamic>();
    final natal = days.natal;
    final own = Engine.instance!.natal;
    return SharedDay(
      myNatal: own == null ? null : NatalChart.fromJson(own),
      part: easy?['id'] as String?,
      hour: hour != null && ahead(hour['end'] as String) ? hour['start'] as String : null,
      hourEnd: hour?['end'] as String?,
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
    final own = await p.repo.natalChart(myId);
    return SharedDay(
      myNatal: own,
      part: part,
      hour: exact && mine.best != null && ahead(mine.best!.window.end) ? mine.best!.window.start : null,
      hourEnd: mine.best?.window.end,
      friendMoon: natal.moonSign ?? natal.moonSignOptions?.first ?? '',
      friendMoonSure: !(natal.moonIsAmbiguous || !f.timeKnown()),
    );
  } catch (_) {
    return null;
  }
}

class _FriendScreenState extends State<FriendScreen> {
  Future<SharedDay?>? _shared;

  /// Never an endless wait (6 Dec 2026): at most 20 seconds, and any error or empty answer shows a
  /// calm message with Try again and Back instead of the loading dots.
  static Future<SharedDay?> _guarded(ProfileController p, Person f) async {
    final started = DateTime.now();
    try {
      final s = await sharedDayFor(p, f).timeout(const Duration(seconds: 20));
      if (s == null) Analytics.error('person', 'server_error', waitS: DateTime.now().difference(started).inSeconds);
      return s;
    } catch (e) {
      debugPrint('Sitara you-two: failed ($e)');
      Analytics.error('person', Analytics.codeFor(e), waitS: DateTime.now().difference(started).inSeconds);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final f = p.people.where((x) => x.id == widget.personId).firstOrNull;
    if (f == null) return const Scaffold(body: SizedBox.shrink());
    _shared ??= _guarded(p, f);
    return Scaffold(
      body: Stack(children: [
        const Positioned(top: 0, left: 0, right: 0, height: 300,
            child: Starfield(color: SitaraColors.dusk, density: 0.2, seed: 41)),
        SafeArea(
          child: FutureBuilder<SharedDay?>(
            future: _shared,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const Center(child: ConvergingDots());
              final s = snap.data;
              if (s == null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('We could not open your day with ${f.name} right now. Please try again in a moment.',
                          textAlign: TextAlign.center, style: SitaraType.body(16)),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => setState(() => _shared = null),
                        style: TextButton.styleFrom(foregroundColor: SitaraColors.ink),
                        child: Text('Try again', style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w600)),
                      ),
                      QuietButton(label: 'Back', onPressed: () => Navigator.of(context).pop()),
                    ]),
                  ),
                );
              }
              final exact = s.hour != null;
              final my = myMoonSign(p.moonSign, s.myNatal);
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
                  Text(pairLine(my.sign, s.friendMoon), style: SitaraType.body(17, color: SitaraColors.inkSoft)),
                  const SizedBox(height: 22),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    if (my.sign.isNotEmpty) SignChip(kind: 'Your Moon sign', sign: my.sure ? my.sign : 'likely ${my.sign}'),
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

/// "Ask Riya": the birth-time invite (story 1, 6 Dec 2026). The sheet shows the message and the
/// link preview card; Send opens the phone's own share options. Never sends on its own.
Future<void> askFriend(BuildContext context, Person f, SharedDay? s) => showInviteComposer(context, person: f);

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
