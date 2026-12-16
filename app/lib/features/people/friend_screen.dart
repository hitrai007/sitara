import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../content/pairs.dart';
import '../../core/refresh_lines.dart';
import '../../core/share_sheet.dart';
import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/analytics.dart';
import '../../services/engine.dart';
import '../../services/local_store.dart';
import '../../services/person_days.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/pair_line.dart';
import '../../widgets/pull_refresh.dart';
import '../../widgets/starfield.dart';
import '../home/home_screen.dart' show cityMinutesNow;
import '../home/home_widgets.dart';
import '../home/reading_v5.dart' show minutesOnDay;
import 'invite_compose.dart';

/// "You and Riya" (v0.7.0 friend loop; rebuilt 1.0.3, docs/pair-view.md). Today and Tomorrow, each
/// with: your hour together and what it suits for the two of you, the day together in three parts,
/// what suits you two, and what is easier another day. A card to send them. Every line comes from
/// the engine (`person` function, engine/src/paircontent.ts) and fits any pair: partner, parent,
/// flatmate, friend. Nothing is ever split per person.
class FriendScreen extends StatefulWidget {
  const FriendScreen({super.key, required this.personId});
  final String personId;

  @override
  State<FriendScreen> createState() => _FriendScreenState();
}

/// One part of the day for both people at once (never per person).
typedef LanePart = ({String id, String start, String end, String word, String tone});

/// The colour group of a lane part: easy, even or slow. 1.0.4 sends `tone`; for older servers it is
/// read from the words ("Still easy" is still easy).
String laneTone(Object? tone, String word) {
  if (tone is String && tone.isNotEmpty) return tone;
  final w = word.toLowerCase();
  return w.contains('easy') ? 'easy' : w.contains('slow') ? 'slow' : 'even';
}

/// What leads "Your hour together" on "You and Riya" and the Home card (kinder words, Hitesh 16 Dec 2026).
/// The headline is never an absence ("No hour suits you both" read like a verdict on the relationship):
/// it names what suits you both next, and never invents an hour.
/// - kind `ahead`: the hour is still to come; `now`: you are inside it ("Now, until 7pm");
/// - `next`: today is over (or today's hour has passed), so it leads with tomorrow; `was` keeps today's
///   passed hour in small grey ("Today's was 6 to 7pm");
/// - `part`: no shared hour, so the easiest part still ahead (easy, else steady, else a quiet day).
typedef HourHead = ({String kind, String label, String title, String sub, String? was, String card, String cardSub});

HourHead hourHeadFor(PairDay pd, {required bool today, PairDay? tomorrow, DateTime? now}) {
  final at = now ?? DateTime.now();
  bool over(String iso) => !DateTime.parse(iso).isAfter(at);
  final when = today ? 'today' : 'tomorrow';
  if (pd.hasHour) {
    final span = formatSpan(pd.hourStart!, pd.hourEnd!);
    final good = pd.suits == null ? '' : 'Good for ${pd.suits}.';
    if (!today || !over(pd.hourEnd!)) {
      if (today && over(pd.hourStart!)) {
        final until = 'Now, until ${LocalClock.fromIso(pd.hourEnd!).format()}';
        return (kind: 'now', label: 'Your hour together', title: until, sub: good, was: null, card: until, cardSub: good);
      }
      return (kind: 'ahead', label: 'Your hour together', title: span, sub: good, was: null, card: span, cardSub: good);
    }
    return _nextDay(tomorrow, was: "Today's was $span.");
  }
  if (pd.lane.isEmpty) {
    // Joined before 1.0.3: only the hour is shared, so nothing can be said about the day itself.
    return (kind: 'part', label: 'Your time together', title: 'Go with the time that works for you both.',
        sub: 'No single hour stands out $when.', was: null, card: 'Your own time', cardSub: 'Go with what works for you both.');
  }
  final ahead = pd.lane.where((x) => !(today && over(x.end))).toList();
  if (ahead.isEmpty && today) return _nextDay(tomorrow);
  final easy = ahead.where((x) => x.tone == 'easy').firstOrNull;
  final even = ahead.where((x) => x.tone == 'even').firstOrNull;
  if (easy != null) {
    return (kind: 'part', label: 'Your time together', title: 'The ${easy.id} suits you both.',
        sub: 'A good time for plans together.', was: null, card: 'The ${easy.id}', cardSub: 'Suits you both $when.');
  }
  if (even != null) {
    return (kind: 'part', label: 'Your time together', title: 'A steady ${even.id} for you both.',
        sub: 'Good for ordinary plans together.', was: null, card: 'The ${even.id}', cardSub: 'Steady for you both $when.');
  }
  return (kind: 'part', label: 'Your time together', title: 'A quiet day for you two.',
      sub: 'A day for simple plans and an easy pace.', was: null, card: 'A quiet day', cardSub: 'For simple plans together.');
}

HourHead _nextDay(PairDay? t, {String? was}) {
  if (t != null && t.hasHour) {
    final span = formatSpan(t.hourStart!, t.hourEnd!);
    return (kind: 'next', label: 'Your hour together', title: 'Tomorrow, $span suits you both.',
        sub: was == null ? 'Today is complete.' : '', was: was, card: 'Tomorrow, $span', cardSub: 'Suits you both.');
  }
  final part = t?.lane.where((x) => x.tone == 'easy').firstOrNull;
  if (part != null) {
    return (kind: 'next', label: 'Your time together', title: 'Tomorrow ${part.id} suits you both.',
        sub: was == null ? 'Today is complete.' : '', was: was, card: 'Tomorrow ${part.id}', cardSub: 'Suits you both.');
  }
  if (t != null && t.lane.isNotEmpty) {
    // Nothing easy tomorrow: say what kind of day it is, not that a part "suits" you both.
    final steady = t.lane.any((x) => x.tone == 'even');
    return (kind: 'next', label: 'Your time together',
        title: steady ? 'A steady day for you both tomorrow.' : 'A quiet day for you two tomorrow.',
        sub: was == null ? 'Today is complete.' : '', was: was,
        card: steady ? 'A steady day tomorrow' : 'A quiet day tomorrow',
        cardSub: steady ? 'Good for ordinary plans together.' : 'For simple plans together.');
  }
  return (kind: 'next', label: was == null ? 'Your time together' : 'Your hour together', title: 'Today is complete.',
      sub: 'See what tomorrow holds for you two.', was: was, card: 'Today is complete', cardSub: 'See tomorrow for you two.');
}

/// Whether the rings meeting may play on this tab (16 Dec 2026). Today: always (once a day). Tomorrow:
/// only when today has no hour together still to come, because then tomorrow's hour is the one that
/// matters, and the screen already points there ("Tomorrow, 6 to 7pm suits you both.").
bool pairMeetsOn({required bool today, PairDay? todayPd, DateTime? now}) {
  if (today) return true;
  if (todayPd == null || !todayPd.hasHour) return true;
  return !DateTime.parse(todayPd.hourEnd!).isAfter(now ?? DateTime.now());
}

/// One day of "You and Riya", worded by the engine.
class PairDay {
  PairDay({
    required this.date,
    this.hourStart,
    this.hourEnd,
    this.theirStart,
    this.theirEnd,
    this.theirCity,
    this.suits,
    this.ask,
    this.lane = const [],
    this.good = const [],
    this.easier = const [],
    this.near = true,
  });
  final String date;
  final String? hourStart, hourEnd; // the whole day's hour together, in your city's time
  final String? theirStart, theirEnd, theirCity; // the same hour on their clock, when they live elsewhere
  final String? suits; // after "Good for "
  final String? ask; // the card's invitation: "Dinner, or chai?"
  final List<LanePart> lane;
  final List<String> good, easier;
  final bool near;

  bool get hasHour => hourStart != null && hourEnd != null;

  /// From one entry of the `person` function's `shared` list (docs/server-api.md section 2b).
  static PairDay? fromJson(Json? j) {
    if (j == null) return null;
    final hour = ((j['hour_day'] ?? j['hour']) as Map?)?.cast<String, dynamic>();
    final theirs = (j['hour_theirs'] as Map?)?.cast<String, dynamic>();
    final w = (j['words'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<String> strings(Object? x) => ((x as List?) ?? const []).cast<String>();
    return PairDay(
      date: j['date'] as String? ?? '',
      hourStart: hour?['start'] as String?,
      hourEnd: hour?['end'] as String?,
      theirStart: theirs?['start'] as String?,
      theirEnd: theirs?['end'] as String?,
      theirCity: theirs?['city'] as String?,
      suits: w['suits'] as String?,
      ask: w['ask'] as String?,
      lane: [
        for (final p in ((w['lane'] as List?) ?? const []).cast<Map>())
          (
            id: p['id'] as String,
            start: p['start'] as String,
            end: p['end'] as String,
            word: p['word'] as String,
            tone: laneTone(p['tone'], p['word'] as String),
          ),
      ],
      good: strings(w['good']),
      easier: strings(w['easier']),
      near: j['near'] as bool? ?? true,
    );
  }
}

/// What the two of you share: from the engine's `person` function, or the preview data.
class SharedDay {
  SharedDay(
      {required this.part,
      required this.hour,
      this.hourEnd,
      required this.friendMoon,
      required this.friendMoonSure,
      this.myNatal,
      this.today,
      this.tomorrow});
  final NatalChart? myNatal; // your own chart, for your Moon sign when the profile holds none
  final String? part; // "evening": the first easy part still ahead today (the people space on Home)
  final String? hour; // ISO start of a shared hour still ahead today (the people space on Home)
  final String? hourEnd; // ISO end of that hour
  final String friendMoon;
  final bool friendMoonSure;
  final PairDay? today, tomorrow; // the full view (1.0.3)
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
    final days = await PersonDays.of(f, fallbackCity: p.currentPlace, profile: p);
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
      today: PairDay.fromJson(today),
      tomorrow: PairDay.fromJson(days.shared(1)),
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
    final lane = <LanePart>[];
    for (final id in const ['morning', 'afternoon', 'evening']) {
      final a = mine.v5?.parts.where((x) => x.id == id).firstOrNull;
      final b = theirs.v5?.parts.where((x) => x.id == id).firstOrNull;
      if (a == null || b == null) continue;
      final tone = !a.hard && !b.hard ? 'easy' : a.hard && b.hard ? 'slow' : 'even';
      final again = lane.isNotEmpty && lane.last.tone == tone;
      const first = {'easy': 'Easy for you both', 'even': 'Even', 'slow': 'Slow for you both'};
      const still = {'easy': 'Still easy', 'even': 'Still even', 'slow': 'Still slow'};
      lane.add((id: id, start: a.start, end: a.end, word: (again ? still : first)[tone]!, tone: tone));
    }
    for (final id in const ['evening', 'afternoon', 'morning']) {
      final x = lane.where((l) => l.id == id).firstOrNull;
      if (x != null && ahead(x.end) && x.tone == 'easy') {
        part = id;
        break;
      }
    }
    final exact = f.joined || f.timeKnown();
    final own = await p.repo.natalChart(myId);
    final best = exact ? mine.best : null;
    // Preview data has no pair words: the engine's general lines stand in (engine/src/paircontent.ts).
    PairDay preview(String d) => PairDay(
          date: d,
          hourStart: best?.window.start,
          hourEnd: best?.window.end,
          suits: best == null ? null : 'a slow meal, or a long talk with phones away',
          ask: best == null ? null : 'Tea together?',
          lane: lane,
          good: const ['Making plans for next week.', 'Sharing one good thing from your day.'],
          easier: const ['Doing too much in one day. One thing together is enough.'],
        );
    return SharedDay(
      myNatal: own,
      part: part,
      hour: best != null && ahead(best.window.end) ? best.window.start : null,
      hourEnd: best?.window.end,
      friendMoon: natal.moonSign ?? natal.moonSignOptions?.first ?? '',
      friendMoonSure: !(natal.moonIsAmbiguous || !f.timeKnown()),
      today: preview(date),
      tomorrow: null,
    );
  } catch (_) {
    return null;
  }
}

class _FriendScreenState extends State<FriendScreen> {
  Future<SharedDay?>? _shared;
  int _day = 0; // 0 today, 1 tomorrow. Stays on Today after 8pm too (Hitesh, 11 Dec 2026).
  final _pull = PullState();

  /// Once a minute, so "Now, until 7pm" starts and ends on time while the screen is open.
  late final Timer _minute;

  @override
  void initState() {
    super.initState();
    _minute = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _minute.cancel();
    _pull.dispose();
    super.dispose();
  }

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

  /// Pull to refresh (1.0.3): asks the server again, then one calm line.
  Future<String?> _refresh(ProfileController p, Person f) async {
    PersonDays.forget(f, fallbackCity: p.currentPlace);
    final next = _guarded(p, f);
    final s = await next;
    if (!mounted) return null;
    if (s == null) return offlineLine;
    setState(() => _shared = Future.value(s));
    return RefreshTalk.instance.next(
      spot: RefreshSpot.pair,
      visit: LocalStore.instance.openSerial,
      dayNumber: DateTime.now().difference(DateTime(2026)).inDays,
    );
  }

  final _meets = <int, bool>{}; // per tab, decided once per screen: the meeting plays once a day per pair

  /// The pair view's day line (1.0.4, widgets/pair_line.dart). The scale runs from sunrise (the
  /// morning part's start) to 10pm, like Home's line; the bindu is now on Today and the start of the
  /// line on Tomorrow, as on your own Tomorrow. The glow and the meeting need an exact hour: a joined friend, or one added with a birth time (1.0.5).
  Widget _line(Person f, PairDay pd, {required bool today, required bool joined, PairDay? todayPd}) {
    final sunrise = pd.lane.isNotEmpty ? pd.lane.first.start : null;
    final sr = sunrise == null ? 6 * 60 : minutesOnDay(sunrise, pd.date);
    double at(int m) => (m - sr) / (22 * 60 - sr);
    final nowMin = sunrise == null ? 12 * 60 : cityMinutesNow(sunrise, debugOverride: ProfileScope.of(context).debugMinutes);
    final hour = pairLineHasHour(f, joined: joined, hasHour: pd.hasHour);
    final from = hour ? at(minutesOnDay(pd.hourStart!, pd.date)).clamp(0.0, 1.0) : null;
    final to = hour ? at(minutesOnDay(pd.hourEnd!, pd.date)).clamp(0.0, 1.0) : null;
    final past = hour && today && !DateTime.parse(pd.hourEnd!).isAfter(DateTime.now());
    final tab = today ? 0 : 1;
    if (!_meets.containsKey(tab) && hour && pairMeetsOn(today: today, todayPd: todayPd)) {
      // Tomorrow's meeting has its own slot, so it plays again on the real day.
      final slot = today ? f.id : '${f.id}_next';
      _meets[tab] = LocalStore.instance.pairMet(slot) != pd.date;
      if (_meets[tab]!) LocalStore.instance.setPairMet(slot, pd.date);
    }
    return PairLine(
      key: ValueKey('line-${pd.date}'),
      now: today ? at(nowMin) : 0,
      hourFrom: from,
      hourTo: to,
      past: past,
      meet: _meets[tab] ?? false,
      pull: _pull,
    );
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
              final my = myMoonSign(p.moonSign, s.myNatal);
              final hasTomorrow = s.tomorrow != null;
              final day = hasTomorrow ? _day : 0;
              final pd = day == 0 ? s.today : s.tomorrow;
              return PullToRefresh(
                state: _pull,
                onRefresh: () => _refresh(p, f),
                child: ListView(
                  // Never past the top: there the line stretches instead (1.0.4).
                  physics: const TopBandPhysics(parent: AlwaysScrollableScrollPhysics()),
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
                    const SizedBox(height: 6),
                    // The day line: the bindu at now, your hour together as a glow (1.0.4).
                    if (pd != null) _line(f, pd, today: day == 0, joined: f.joined, todayPd: s.today),
                    PullFollow.box(
                      state: _pull,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const SizedBox(height: 18),
                    PullLine(state: _pull, center: true, otherwise: const SizedBox(height: 0)),
                    const SizedBox(height: 16),
                    Text(f.joined ? 'JOINED' : 'ADDED BY YOU', style: SitaraType.label(11)),
                    const SizedBox(height: 10),
                    Text('You and ${f.name}', style: SitaraType.display(36)),
                    const SizedBox(height: 14),
                    Text(pairLine(my.sign, s.friendMoon), style: SitaraType.body(16, color: SitaraColors.inkSoft)),
                    const SizedBox(height: 16),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      if (my.sign.isNotEmpty) SignChip(kind: 'Your Moon sign', sign: my.sure ? my.sign : 'likely ${my.sign}'),
                      if (s.friendMoon.isNotEmpty) SignChip(kind: "${f.name}'s Moon sign", sign: s.friendMoonSure ? s.friendMoon : 'likely ${s.friendMoon}'),
                    ]),
                    const SizedBox(height: 28),
                    if (hasTomorrow) ...[
                      _DaySwitch(day: day, onDay: (d) => setState(() => _day = d)),
                      const SizedBox(height: 10),
                    ],
                    if (pd != null) ...[
                      Text(formatContractDate(pd.date).toUpperCase(), style: SitaraType.label(11, color: SitaraColors.dusk)),
                      const SizedBox(height: 18),
                      _PairDayView(
                        f: f,
                        pd: pd,
                        today: day == 0,
                        tomorrow: s.tomorrow,
                        onTomorrow: hasTomorrow ? () => setState(() => _day = 1) : null,
                        onAsk: () => askFriend(context, f, s),
                      ),
                    ],
                    const SizedBox(height: 18),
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
                    const SizedBox(height: 26),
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
                      ]),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _DaySwitch extends StatelessWidget {
  const _DaySwitch({required this.day, required this.onDay});
  final int day;
  final ValueChanged<int> onDay;

  @override
  Widget build(BuildContext context) {
    Widget pill(String label, int d) => Expanded(
          child: Semantics(
            selected: day == d,
            button: true,
            child: GestureDetector(
              onTap: () => onDay(d),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: SitaraMotion.quick,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Fade to transparent PAPER, not Colors.transparent (transparent black): lerping paper
                  // to black greyed both pills mid-animation, as if both were pressed (Hitesh, 17 Dec 2026).
                  color: day == d ? SitaraColors.paper : SitaraColors.paper.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(label,
                    style: SitaraType.body(15,
                        color: day == d ? SitaraColors.ink : SitaraColors.muted,
                        weight: day == d ? FontWeight.w600 : FontWeight.w400)),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: SitaraColors.paperDeep, borderRadius: BorderRadius.circular(999)),
      child: Row(children: [pill('Today', 0), pill('Tomorrow', 1)]),
    );
  }
}

/// One day of "You and Riya": the hour, the day together, good for you two, easier another day.
class _PairDayView extends StatelessWidget {
  const _PairDayView({
    required this.f,
    required this.pd,
    required this.today,
    required this.tomorrow,
    required this.onTomorrow,
    required this.onAsk,
  });
  final Person f;
  final PairDay pd;
  final bool today;
  final PairDay? tomorrow;
  final VoidCallback? onTomorrow;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    bool over(String iso) => !DateTime.parse(iso).isAfter(now);
    final passed = today && pd.hasHour && over(pd.hourEnd!);
    final timeKnown = f.joined || f.timeKnown();
    final head = hourHeadFor(pd, today: today, tomorrow: tomorrow, now: now);
    // "11:35am to 12:30pm" never splits across two lines inside the sentence.
    final headTitle = head.title.replaceAllMapped(RegExp(r'\S+ to \S+[ap]m'), (m) => m[0]!.replaceAll(' ', '\u00A0'));
    final dayOver = today && pd.lane.isNotEmpty && pd.lane.every((x) => over(x.end));
    final ask = !timeKnown && !pd.hasHour; // no birth time: the rough easiest part, and a way to ask
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionLabel(ask ? 'Your time together' : head.label),
      const SizedBox(height: 8),
      if (ask) ...[
        Text(headTitle, style: SitaraType.display(23, color: SitaraColors.dusk)),
        const SizedBox(height: 10),
        Text("With ${f.name}'s birth time, Sitara can find the exact hour you share.",
            style: SitaraType.body(14.5, color: SitaraColors.muted)),
        const SizedBox(height: 14),
        SitaraButton(label: 'Ask ${f.name} for the exact hour', onPressed: onAsk),
        const SizedBox(height: 6),
        Text("${f.name} adds it in Sitara. You won't see it.", style: SitaraType.body(12.5, color: SitaraColors.muted)),
      ] else if (head.kind == 'ahead' || head.kind == 'now') ...[
        OneLineTime(head.title, style: SitaraType.display(38, color: SitaraColors.dusk)),
        if (pd.theirStart != null && pd.theirEnd != null) ...[
          const SizedBox(height: 2),
          Text("${f.name}'s time${pd.theirCity == null ? '' : ' in ${pd.theirCity}'}: ${formatSpan(pd.theirStart!, pd.theirEnd!)}",
              style: SitaraType.body(13.5, color: SitaraColors.dusk)),
        ],
        if (head.sub.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(head.sub, style: SitaraType.body(16.5)),
        ],
        const SizedBox(height: 6),
        Text('This hour is in an easy part of the day for you both.', style: SitaraType.body(13.5, color: SitaraColors.muted)),
      ] else ...[
        // No shared hour, or today is over: lead with what suits you both next (Hitesh, 16 Dec 2026).
        Text(headTitle, style: SitaraType.display(23, color: SitaraColors.dusk)),
        if (head.sub.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(head.sub, style: SitaraType.body(14.5, color: SitaraColors.muted)),
        ],
        if (head.was != null) ...[
          const SizedBox(height: 6),
          Text(head.was!, style: SitaraType.body(14, color: SitaraColors.muted)),
        ],
        if (head.kind == 'part' && today && tomorrow?.hasHour == true) ...[
          const SizedBox(height: 4),
          Text("Tomorrow's hour together: ${formatSpan(tomorrow!.hourStart!, tomorrow!.hourEnd!)}.",
              style: SitaraType.body(14.5, color: SitaraColors.muted)),
        ],
        if (head.kind == 'next' && onTomorrow != null)
          Align(
            alignment: Alignment.centerLeft,
            // Back by the button's own side padding, so its words line up with the text above.
            child: Transform.translate(
              offset: const Offset(-12, 0),
              child: QuietButton(label: 'See tomorrow together', color: SitaraColors.dusk, onPressed: onTomorrow!),
            ),
          ),
      ],
      if (pd.lane.isNotEmpty) ...[
        const SizedBox(height: 28),
        const SectionLabel('Your day together'),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, x) in pd.lane.indexed) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: _LaneCell(part: x, done: today && over(x.end))),
          ],
        ]),
      ],
      if (pd.good.isNotEmpty) ...[
        const SizedBox(height: 26),
        const SectionLabel('Good for you two'),
        for (final line in pd.good) _Dot(line: line, color: SitaraColors.strong),
      ],
      // At most two, and gone once the day is over: cautions for a finished day only weigh (16 Dec 2026).
      if (pd.easier.isNotEmpty && !dayOver) ...[
        const SizedBox(height: 22),
        const SectionLabel('Go easy on'),
        for (final line in pd.easier.take(2)) _Dot(line: line, color: SitaraColors.careful),
      ],
      if (pd.hasHour && !passed) ...[
        const SizedBox(height: 26),
        Builder(
          builder: (ctx) => SitaraButton(label: 'Send this to ${f.name}', onPressed: () => showPairCard(ctx, f, pd, today: today)),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text('Sends a card with your hour and what it suits. No birth details, no signs.',
              textAlign: TextAlign.center, style: SitaraType.body(12.5, color: SitaraColors.muted)),
        ),
      ],
    ]);
  }
}

class _LaneCell extends StatelessWidget {
  const _LaneCell({required this.part, required this.done});
  final LanePart part;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final color = switch (part.tone) {
      'easy' => SitaraColors.good,
      'slow' => SitaraColors.careful,
      _ => SitaraColors.paperDeep,
    };
    final name = '${part.id[0].toUpperCase()}${part.id.substring(1)}';
    return Opacity(
      opacity: done ? 0.5 : 1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))),
        const SizedBox(height: 6),
        Text(name, style: SitaraType.body(12, color: SitaraColors.muted)),
        Text(part.word, semanticsLabel: done ? '${part.word}, over' : null, style: SitaraType.body(13.5)), // a part that is over keeps its word, dimmed (not "done")
      ]),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.line, required this.color});
  final String line;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(line, style: SitaraType.body(15.5))),
        ]),
      );
}

/// On a joined friend's day (Home, 1.0.3): your hour together, in place of the rough "good window"
/// worked out without their birth time, which differed from the hour on their own phone (Hitesh,
/// 10 Dec 2026). Taps through to "You and Riya".
class HourTogetherBlock extends StatefulWidget {
  const HourTogetherBlock({super.key, required this.profile, required this.person, required this.day});
  final ProfileController profile;
  final Person person;
  final int day; // 0 today, 1 tomorrow

  @override
  State<HourTogetherBlock> createState() => _HourTogetherBlockState();
}

class _HourTogetherBlockState extends State<HourTogetherBlock> {
  late Future<SharedDay?> _s = sharedDayFor(widget.profile, widget.person);

  @override
  void didUpdateWidget(HourTogetherBlock old) {
    super.didUpdateWidget(old);
    if (old.person.id != widget.person.id) _s = sharedDayFor(widget.profile, widget.person);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.person;
    return FutureBuilder<SharedDay?>(
      future: _s,
      builder: (context, snap) {
        final s = snap.data;
        final pd = widget.day == 0 ? s?.today : s?.tomorrow;
        final head = pd == null ? null : hourHeadFor(pd, today: widget.day == 0, tomorrow: s?.tomorrow);
        final String label = head?.label ?? 'Your hour together';
        final String title = head?.card ?? (snap.connectionState == ConnectionState.done ? 'Not ready yet' : '');
        final String line = head?.cardSub ?? '';
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.of(context).push(calmRoute(FriendScreen(personId: f.id), duration: SitaraMotion.calm)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(color: SitaraColors.paperDeep, borderRadius: BorderRadius.circular(20)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionLabel(label),
                const SizedBox(height: 4),
                OneLineTime(title, style: SitaraType.display(30, color: SitaraColors.dusk)),
                if (line.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(line, style: SitaraType.body(15)),
                ],
                const SizedBox(height: 10),
                Text('See your day together', style: SitaraType.body(15, color: SitaraColors.dusk)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Text("${f.name}'s own good hours need ${f.name}'s birth time, which stays on ${f.name}'s phone.",
              style: SitaraType.body(13, color: SitaraColors.muted)),
        ]);
      },
    );
  }
}

/// The words for the card's message. First person, with the day said plainly, because the friend
/// reads it later and as themselves. When they live elsewhere, their own clock time.
String pairCardText(PairDay pd, {required bool today}) {
  final theirs = pd.theirStart != null && pd.theirEnd != null;
  final span = theirs ? formatSpan(pd.theirStart!, pd.theirEnd!) : formatSpan(pd.hourStart!, pd.hourEnd!);
  // "A good hour for us", not "our hour": a friend without the app reads it cold (Fable, 11 Dec 2026).
  return 'A good hour for us ${today ? 'today' : 'tomorrow'}: $span${theirs ? ' your time' : ''}. ${pd.ask ?? ''}'.trim();
}

/// "Send this to Riya" (1.0.3): a 4:5 card that reads as an invitation, never a report. Both
/// names, the hour, the invitation and what the hour suits, the day together. Nothing to hold off
/// on, no signs, no birth details.
Future<void> showPairCard(BuildContext context, Person f, PairDay pd, {required bool today}) {
  return showDialog<void>(
    context: context,
    barrierColor: SitaraColors.ink.withValues(alpha: 0.55),
    builder: (_) => _PairCardDialog(f: f, pd: pd, today: today, me: ProfileScope.read(context).name),
  );
}

class _PairCardDialog extends StatefulWidget {
  const _PairCardDialog({required this.f, required this.pd, required this.today, required this.me});
  final Person f;
  final PairDay pd;
  final bool today;
  final String me;

  @override
  State<_PairCardDialog> createState() => _PairCardDialogState();
}

class _PairCardDialogState extends State<_PairCardDialog> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final box = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final res = await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'image/png', name: 'sitara-our-hour.png')],
        text: pairCardText(widget.pd, today: widget.today),
        sharePositionOrigin: mounted ? shareOrigin(context) : null,
      );
      if (res.status != ShareResultStatus.dismissed) Analytics.log('share_card', {'what': 'pair', 'day': widget.today ? 'today' : 'tomorrow'});
    } catch (e) {
      if (mounted) shareFailed(context, e, 'pair card');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width * 0.78;
    final pd = widget.pd;
    final me = widget.me.trim().isEmpty ? 'Me' : widget.me.trim().split(RegExp(r'\s+')).first;
    final theirs = pd.theirStart != null && pd.theirEnd != null;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(
          key: _key,
          // As tall as its words, never shorter than square, the group centred (1.0.4): the old fixed
          // 4:5 card with a spacer left an empty gap on short days (Hitesh, 11 Dec 2026).
          child: Container(
            width: w,
            constraints: BoxConstraints(minHeight: w),
            decoration: BoxDecoration(color: SitaraColors.paper, borderRadius: BorderRadius.circular(18)),
            padding: EdgeInsets.fromLTRB(w * 0.08, w * 0.09, w * 0.08, w * 0.06),
            child: Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              // The date, not "today": the card is often opened later.
              Text(formatContractDate(pd.date).toUpperCase(), style: SitaraType.label(w * 0.03, color: SitaraColors.dusk)),
              SizedBox(height: w * 0.025),
              Text('$me and ${widget.f.name}', style: SitaraType.display(w * 0.085)),
              SizedBox(height: w * 0.05),
              Text(widget.today ? 'OUR HOUR TOGETHER' : 'OUR HOUR TOMORROW', style: SitaraType.label(w * 0.03)),
              SizedBox(height: w * 0.01),
              OneLineTime(theirs ? '${formatSpan(pd.hourStart!, pd.hourEnd!)} for me' : formatSpan(pd.hourStart!, pd.hourEnd!),
                  style: SitaraType.display(w * (theirs ? 0.07 : 0.095), color: SitaraColors.dusk)),
              if (theirs)
                OneLineTime('${formatSpan(pd.theirStart!, pd.theirEnd!)} for you', style: SitaraType.display(w * 0.07, color: SitaraColors.dusk)),
              if (pd.ask != null) ...[
                SizedBox(height: w * 0.02),
                Text(pd.ask!, style: SitaraType.display(w * 0.058)),
              ],
              if (pd.suits != null)
                Text('Good for ${pd.suits}.', style: SitaraType.body(w * 0.04, color: SitaraColors.inkSoft)),
              if (pd.lane.isNotEmpty) SizedBox(height: w * 0.05),
              if (pd.lane.isNotEmpty)
                Row(children: [
                  for (final (i, x) in pd.lane.indexed) ...[
                    if (i > 0) SizedBox(width: w * 0.01),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          height: w * 0.02,
                          decoration: BoxDecoration(
                            color: switch (x.tone) {
                              'easy' => SitaraColors.good,
                              'slow' => SitaraColors.careful,
                              _ => SitaraColors.paperDeep,
                            },
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        SizedBox(height: w * 0.01),
                        Text('${x.id[0].toUpperCase()}${x.id.substring(1)}', style: SitaraType.body(w * 0.028, color: SitaraColors.muted)),
                      ]),
                    ),
                  ],
                ]),
              if (pd.good.isNotEmpty) ...[
                SizedBox(height: w * 0.03),
                Text('Also good for us: ${pd.good.first[0].toLowerCase()}${pd.good.first.substring(1)}',
                    style: SitaraType.body(w * 0.034)),
              ],
              SizedBox(height: w * 0.035),
              Container(height: 1, color: SitaraColors.paperDeep),
              SizedBox(height: w * 0.025),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Image.asset('assets/brand/wordmark.png', height: w * 0.06),
                const Spacer(),
                Text('sitara.today', style: SitaraType.body(w * 0.032, color: SitaraColors.muted)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: w,
          child: SitaraButton(label: _busy ? 'Getting it ready' : 'Send', dark: true, onPressed: _busy ? null : _share),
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

/// Whether the pair day line shows the hour together as a glow with the two rings meeting (1.0.5).
/// It needs an exact hour: a friend who joined from your link, or one you added WITH a birth time.
/// 1.0.4 asked for a joined friend only, so Richa, added by Hitesh with her birth time, showed the
/// exact hour in words but no glow (Hitesh, 14 Dec 2026).
bool pairLineHasHour(Person f, {required bool joined, required bool hasHour}) => (joined || f.timeKnown()) && hasHour;
