import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/share_sheet.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../services/analytics.dart';
import '../../services/engine.dart';
import '../../services/local_store.dart';
import '../../services/person_days.dart';
import '../../services/reminder.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../people/day_for_sheet.dart';
import '../people/friend_screen.dart' show sharedDayFor;
import '../people/invite_compose.dart';
import 'home_widgets.dart';
import 'reading_v5.dart' show minutesOnDay;
import 'share_card.dart';

// The good wish (6 Dec 2026, docs/good-wish.md; approved design
// https://claude.ai/artifact/6EQYJjaEtfErMTNUYSin4p).
//
// About once a week, in the people space after your own reading, a soft card suggests sending
// someone a good wish in Jupiter's hour (in Vedic tradition, the hour of blessings and generosity).
// The engine writes the hour and the lines into Today (`home.wish`); this file decides whether the
// card shows, who it names, and handles sending. Names and who got a wish stay on this phone.
// Sending a wish is always possible from the share menu and from each person's screen.

/// Slower bands: the person named on the card has one of these days (about 1 in 7, D80). The card
/// never says so.
const _slower = {'rough', 'careful'};

int _days(String a, String b) => DateTime.parse(b).difference(DateTime.parse(a)).inDays;

/// The card's memory on this phone (LocalStore.wishState).
class _WishMemory {
  String? lastCard; // city date the last card showed
  bool engaged = false; // anything tapped on that card except "Not today"
  int misses = 0; // cards in a row with no action
  Map<String, String> named = {}; // person id to the date they were last named
  Map<String, dynamic>? today; // {date, mode, person, line, skipped, reminded, sent}

  static _WishMemory load() {
    final m = _WishMemory();
    final s = LocalStore.instance.wishState;
    if (s == null) return m;
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      m.lastCard = j['lastCard'] as String?;
      m.engaged = j['engaged'] as bool? ?? false;
      m.misses = j['misses'] as int? ?? 0;
      m.named = ((j['named'] as Map?) ?? const {}).cast<String, String>();
      m.today = (j['today'] as Map?)?.cast<String, dynamic>();
    } catch (_) {}
    return m;
  }

  void save() => LocalStore.instance.wishState = jsonEncode({
        'lastCard': lastCard,
        'engaged': engaged,
        'misses': misses,
        'named': named,
        'today': today,
      });
}

/// What today's card shows.
class WishCardData {
  WishCardData({
    required this.block,
    required this.hour,
    required this.person,
    required this.line,
    required this.date,
    this.reminded = false,
    this.sent = false,
  });
  final WishBlock block;
  final TimeWindow? hour; // null once sent and the hour has passed
  final Person? person; // null: the open card that names nobody
  final WishLine line;
  final String date;
  bool reminded;
  bool sent;
}

/// The first of today's Jupiter hours that has not ended, by the city's clock.
TimeWindow? nextJupiterHour(WishBlock b, String date, int nowMin) {
  for (final h in b.hours) {
    if (minutesOnDay(h.end, date) > nowMin) return h;
  }
  return null;
}

bool inHour(TimeWindow h, String date, int nowMin) =>
    minutesOnDay(h.start, date) <= nowMin && nowMin < minutesOnDay(h.end, date);

/// Decides today's card (docs/good-wish.md, "When the card shows"). Once decided, the same card
/// stays all day. Returns null when there is no card today.
Future<WishCardData?> decideWish(ProfileController p, Reading r, String date, int nowMin) async {
  final block = r.wish;
  if (block == null) return null;
  final mem = _WishMemory.load();
  final hour = nextJupiterHour(block, date, nowMin);
  final t = mem.today;

  // Already decided today: the same card, or nothing after "Not today".
  if (t != null && t['date'] == date) {
    if (t['skipped'] == true) return null;
    if (hour == null && t['sent'] != true) return null; // the hour is over: the card goes away
    final person = p.onToday.where((f) => f.id == t['person']).firstOrNull;
    final line = person == null
        ? block.open
        : block.persons.where((x) => x.id == t['line']).firstOrNull ?? block.persons.firstOrNull ?? block.open;
    return WishCardData(
      block: block,
      hour: hour,
      person: person,
      line: line,
      date: date,
      reminded: t['reminded'] == true,
      sent: t['sent'] == true,
    );
  }
  if (hour == null) return null;

  // Not in the first 3 days with Sitara: value first.
  final consent = LocalStore.instance.consentAt;
  final first = consent != null && consent.length >= 10 ? consent.substring(0, 10) : LocalStore.instance.firstDay;
  final age = _days(first, date);
  if (age < 3) return null;

  // At most one card in 7 days; two missed cards in a row wait 14 days, four wait 28 (G1).
  final misses = mem.lastCard == null ? 0 : (mem.engaged ? 0 : mem.misses + 1);
  final gap = mem.lastCard == null ? null : _days(mem.lastCard!, date);
  final wait = misses >= 4 ? 28 : misses >= 2 ? 14 : 7;
  if (gap != null && gap < wait) return null;

  // Who to name: someone shown on Today with a slower day, a settled Moon sign, and not named in
  // the last 30 days; the one named longest ago first.
  Person? person;
  if (Engine.servesSelf(p)) {
    final candidates = <Person>[];
    for (final f in p.onToday) {
      final last = mem.named[f.id];
      if (last != null && _days(last, date) < 30) continue;
      final days = await PersonDays.of(f, fallbackCity: p.currentPlace, profile: p);
      final tone = days?.reading(0)?.tone;
      if (days == null || tone == null || !_slower.contains(tone) || days.natal.moonSign == null) continue;
      candidates.add(f);
    }
    candidates.sort((a, b) => (mem.named[a.id] ?? '').compareTo(mem.named[b.id] ?? ''));
    person = candidates.firstOrNull;
  }
  // Nobody to name: the open card, with Thursdays (Jupiter's own day) first. On other days only
  // after 10 days without a card, so people who never open on a Thursday still see one.
  if (person == null && !block.thursday && (gap ?? age) < 10) return null;

  final line = person == null ? block.open : block.persons.first;
  mem
    ..lastCard = date
    ..engaged = false
    ..misses = misses
    ..today = {'date': date, 'mode': person == null ? 'open' : 'person', 'person': person?.id, 'line': line.id};
  if (person != null) mem.named[person.id] = date;
  mem.save();
  Analytics.log('wish_shown', {'mode': person == null ? 'open' : 'person', 'ids': [block.story.id, line.id]});
  return WishCardData(block: block, hour: hour, person: person, line: line, date: date);
}

void _markToday(String key) {
  final mem = _WishMemory.load();
  if (mem.today == null) return;
  mem.today![key] = true;
  if (key != 'skipped') mem.engaged = true;
  mem.save();
}

/// Story and person lines with "Jupiter" tappable (opens the Jupiter's hour sheet).
class _JupiterText extends StatefulWidget {
  const _JupiterText(this.text, {required this.style, required this.onJupiter});
  final String text;
  final TextStyle style;
  final VoidCallback onJupiter;

  @override
  State<_JupiterText> createState() => _JupiterTextState();
}

class _JupiterTextState extends State<_JupiterText> {
  late final _tap = TapGestureRecognizer()..onTap = widget.onJupiter;

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.text.indexOf('Jupiter');
    if (i < 0) return Text(widget.text, style: widget.style);
    return Text.rich(TextSpan(style: widget.style, children: [
      TextSpan(text: widget.text.substring(0, i)),
      TextSpan(
        text: 'Jupiter',
        recognizer: _tap,
        style: const TextStyle(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted),
      ),
      TextSpan(text: widget.text.substring(i + 7)),
    ]));
  }
}

/// The weekly card: before the hour ("Remind me"), during it ("Send"), and the one line after sending.
class GoodWishCard extends StatefulWidget {
  const GoodWishCard({super.key, required this.data, required this.nowMin, required this.cityName, required this.onGone});
  final WishCardData data;
  final int nowMin;
  final String cityName;
  final VoidCallback onGone;

  @override
  State<GoodWishCard> createState() => _GoodWishCardState();
}

class _GoodWishCardState extends State<GoodWishCard> {
  WishCardData get d => widget.data;

  Future<void> _remind() async {
    final h = d.hour!;
    final who = d.person?.name;
    final ok = await Reminder.at(
      h.start,
      title: "Jupiter's hour has started",
      body: who == null ? 'A good time to send someone a good wish.' : 'A good time to send $who a good wish.',
    );
    if (!mounted) return;
    if (ok) {
      _markToday('reminded');
      Analytics.log('wish_remind');
      setState(() => d.reminded = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SitaraColors.ink,
        content: Text('Notifications are off for Sitara on this phone, so the reminder could not be set.',
            style: SitaraType.body(14, color: SitaraColors.paper)),
      ));
    }
  }

  void _skip() {
    _markToday('skipped');
    Analytics.log('wish_skip');
    widget.onGone();
  }

  Future<void> _send() async {
    _markToday('composed');
    final sent = await showWishComposer(context, to: d.person, from: 'card', block: d.block, date: d.date);
    if (sent && mounted) {
      _markToday('sent');
      setState(() => d.sent = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (d.sent) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          d.person == null ? 'Sent. Your good wish is on its way.' : 'Sent. Your good wish is on its way to ${d.person!.name}.',
          style: SitaraType.display(18, color: SitaraColors.inkSoft),
        ),
      );
    }
    final h = d.hour!;
    final during = inHour(h, d.date, widget.nowMin);
    final start = LocalClock.fromIso(h.start).format();
    final personLine = d.person == null ? d.line.text : d.line.withName(d.person!.name);
    void jupiter() => showJupiterSheet(context, hour: h, cityName: widget.cityName);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [SitaraColors.dusk.withValues(alpha: 0.10), SitaraColors.gold.withValues(alpha: 0.10)],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('A good wish', style: SitaraType.display(22)),
        const SizedBox(height: 10),
        _JupiterText(d.block.story.text, style: SitaraType.body(15.5, color: SitaraColors.inkSoft), onJupiter: jupiter),
        const SizedBox(height: 6),
        Text(personLine, style: SitaraType.body(15.5, color: SitaraColors.ink, weight: FontWeight.w500)),
        const SizedBox(height: 16),
        // The time is never inside a sentence: it has its own row (copy rule, 6 Dec 2026).
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(during ? "Jupiter's hour is on now, until " : "Jupiter's hour  ",
              style: SitaraType.body(13.5, color: SitaraColors.muted)),
          Flexible(
            child: OneLineTime(during ? LocalClock.fromIso(h.end).format() : formatSpan(h.start, h.end),
                style: SitaraType.display(19, color: SitaraColors.dusk)),
          ),
        ]),
        const SizedBox(height: 16),
        if (during)
          SitaraButton(
            label: d.person == null ? 'Send a good wish' : 'Send ${d.person!.name} a good wish',
            onPressed: _send,
          )
        else if (d.reminded)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text("We'll remind you at $start.", style: SitaraType.body(15, color: SitaraColors.inkSoft)),
          )
        else
          SitaraButton(label: 'Remind me at $start', onPressed: _remind),
        Center(child: QuietButton(label: 'Not today', onPressed: _skip)),
      ]),
    );
  }
}

/// Tapping "Jupiter": what Jupiter's hour is, plainly, and today's hour in the city.
Future<void> showJupiterSheet(BuildContext context, {TimeWindow? hour, required String cityName}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("Jupiter's hour", style: SitaraType.display(26)),
          const SizedBox(height: 12),
          Text('In Vedic tradition, every hour of the day belongs to one of seven planets, in a fixed order '
              'that starts at sunrise. These hours are called horas.', style: SitaraType.body(16)),
          const SizedBox(height: 10),
          Text("Jupiter's hour has long been called the hour of blessings and generosity. People kept "
              'Jupiter\'s hour for giving, teaching and wishing others well.', style: SitaraType.body(16)),
          if (hour != null) ...[
            const SizedBox(height: 10),
            Text('Sitara works out the Jupiter hours from sunrise and sunset in $cityName. Today, '
                "your Jupiter's hour during waking hours is:", style: SitaraType.body(16)),
            const SizedBox(height: 6),
            OneLineTime(formatSpan(hour.start, hour.end), style: SitaraType.display(22, color: SitaraColors.dusk)),
          ],
          const SizedBox(height: 14),
          Text("This is a tradition, not a promise. Jupiter's hour suits kindness. A good wish does not change "
              "anyone's day.", style: SitaraType.body(14, color: SitaraColors.muted)),
        ]),
      ),
    ),
  );
}

// ---- Starters ----------------------------------------------------------------------------------

/// Used when today's reading has no wish block (no suitable Jupiter hour, or an older reading).
const _fallbackStarters = [
  WishLine('W1', 'Thinking of you. Sending you a good wish.'),
  WishLine('W3', 'Sending you a good wish, just because.'),
  WishLine('W9', 'No reason, just thinking of you and wishing you well.'),
];

/// Starters whose time tag fits the clock (day before 5pm, afternoon 12 to 5pm, evening from 5pm,
/// night from 8pm), without {name} when the wish is for "someone else". At most three.
List<WishLine> startersFor(WishBlock? b, int nowMin, {required bool named}) {
  bool fits(String tag) => switch (tag) {
        'day' => nowMin < 17 * 60,
        'afternoon' => nowMin >= 12 * 60 && nowMin < 17 * 60,
        'evening' => nowMin >= 17 * 60,
        'night' => nowMin >= 20 * 60,
        _ => true,
      };
  final all = (b?.starters.isNotEmpty ?? false) ? b!.starters : _fallbackStarters;
  final ok = all.where((s) => fits(s.tag) && (named || !s.hasName)).toList();
  // A timed starter first when one fits, so the choice feels made for now.
  final timed = ok.where((s) => s.tag != 'any').take(1);
  return [...timed, ...ok.where((s) => s.tag == 'any')].take(3).toList();
}

// ---- Writing sheet -----------------------------------------------------------------------------

/// "Send a good wish": who it is for, three starters, the words, a preview of the card, and Send,
/// which opens the phone's own share options. Returns true when the share options were used.
Future<bool> showWishComposer(BuildContext context,
    {Person? to, required String from, WishBlock? block, String? date}) async {
  Analytics.log('wish_compose', {'from': from});
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SheetClose(child: _WishComposer(to: to, from: from, block: block, date: date)),
    ),
  );
  return r == true;
}

class _WishComposer extends StatefulWidget {
  const _WishComposer({this.to, required this.from, this.block, this.date});
  final Person? to;
  final String from;
  final WishBlock? block;
  final String? date;

  @override
  State<_WishComposer> createState() => _WishComposerState();
}

class _WishComposerState extends State<_WishComposer> {
  late Person? _to = widget.to;
  final _text = TextEditingController();
  final _card = GlobalKey();
  String? _starter; // id of the starter used, if any
  String _starterText = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String get _date => widget.date ?? (Engine.on ? Engine.instance!.cityToday() : _ymd(DateTime.now()));
  static String _ymd(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  int get _nowMin {
    final h = widget.block?.hours.firstOrNull;
    if (h != null) return _cityMinutes(h.start);
    final n = DateTime.now();
    return n.hour * 60 + n.minute;
  }

  /// Minutes past midnight now in the zone of [iso] (the city), never the phone's zone.
  static int _cityMinutes(String iso) {
    final m = RegExp(r'([+-])(\d{2}):(\d{2})$').firstMatch(iso);
    var off = Duration.zero;
    if (m != null) {
      final mins = int.parse(m.group(2)!) * 60 + int.parse(m.group(3)!);
      off = Duration(minutes: m.group(1) == '-' ? -mins : mins);
    }
    final now = DateTime.now().toUtc().add(off);
    return now.hour * 60 + now.minute;
  }

  TimeWindow? get _hour => widget.block == null ? null : nextJupiterHour(widget.block!, _date, _nowMin);

  Future<void> _send() async {
    final words = _text.text.trim();
    if (words.isEmpty) return;
    setState(() => _busy = true);
    try {
      final h = _hour;
      final inside = h != null && inHour(h, _date, _nowMin);
      final box = _card.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      // The words go twice: printed on the card (some apps drop text sent with a picture) and as text.
      final res = await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'image/png', name: 'a-good-wish.png')],
        text: words,
        sharePositionOrigin: mounted ? shareOrigin(context) : null,
      );
      if (res.status == ShareResultStatus.dismissed) return;
      Analytics.log('wish_sent', {
        'from': widget.from,
        'in_hour': inside,
        'starter': _starter != null,
        'edited': _starter == null || words != _starterText,
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) shareFailed(context, e, 'good wish');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final h = _hour;
    final inside = h != null && inHour(h, _date, _nowMin);
    final starters = startersFor(widget.block, _nowMin, named: _to != null);
    final w = MediaQuery.sizeOf(context).width * 0.62;
    Widget chip(String label, bool on, VoidCallback tap) => ChoiceChip(
          label: Text(label, style: SitaraType.body(14.5, color: on ? SitaraColors.paper : SitaraColors.ink)),
          selected: on,
          showCheckmark: false,
          selectedColor: SitaraColors.ink,
          backgroundColor: SitaraColors.paperDeep.withValues(alpha: 0.6),
          side: BorderSide.none,
          shape: const StadiumBorder(),
          onSelected: (_) {
            HapticFeedback.selectionClick();
            tap();
          },
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Send a good wish', style: SitaraType.display(26)),
          const SizedBox(height: 16),
          Text('Who is it for?', style: SitaraType.body(14, color: SitaraColors.muted)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in p.people) chip(f.name, _to?.id == f.id, () => setState(() => _to = f)),
            chip('Someone else', _to == null, () => setState(() => _to = null)),
          ]),
          const SizedBox(height: 18),
          Text('Pick a start, or write your own.', style: SitaraType.body(14, color: SitaraColors.muted)),
          const SizedBox(height: 8),
          for (final s in starters)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  final t = _to == null ? s.text : s.withName(_to!.name);
                  _starter = s.id;
                  _starterText = t;
                  _text.text = t;
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _starter == s.id ? SitaraColors.dusk : SitaraColors.paperDeep),
                  ),
                  child: Text(_to == null ? s.text : s.withName(_to!.name), style: SitaraType.body(14.5, color: SitaraColors.ink)),
                ),
              ),
            ),
          const SizedBox(height: 6),
          TextField(
            controller: _text,
            minLines: 2,
            maxLines: 4,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            style: SitaraType.body(16, color: SitaraColors.ink),
            decoration: InputDecoration(
              hintText: 'Your words',
              hintStyle: SitaraType.body(16, color: SitaraColors.muted),
              filled: true,
              fillColor: SitaraColors.paperDeep.withValues(alpha: 0.5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          if (h != null && !inside)
            Text.rich(TextSpan(style: SitaraType.body(13.5, color: SitaraColors.muted), children: [
              const TextSpan(text: "Jupiter's hour today: "),
              TextSpan(text: formatSpan(h.start, h.end), style: SitaraType.body(13.5, color: SitaraColors.dusk)),
              const TextSpan(text: '. You can send now, or wait for Jupiter\'s hour.'),
            ])),
          if (inside)
            Text("Jupiter's hour is on now. Your card will say so.", style: SitaraType.body(13.5, color: SitaraColors.dusk)),
          const SizedBox(height: 18),
          Center(
            child: RepaintBoundary(
              key: _card,
              child: WishCardImage(
                width: w,
                words: _text.text.trim().isEmpty ? 'Your words appear here.' : _text.text.trim(),
                from: p.name,
                footer: inside ? "Made in Jupiter's hour, ${_shortDate(_date)}" : _shortDate(_date),
              ),
            ),
          ),
          const SizedBox(height: 18),
          SitaraButton(
            label: _busy ? 'Getting it ready' : 'Send',
            onPressed: _busy || _text.text.trim().isEmpty ? null : _send,
          ),
          const SizedBox(height: 8),
          Center(
            child: Text('Opens your phone\'s share options: Messages, WhatsApp and others.',
                textAlign: TextAlign.center, style: SitaraType.body(12.5, color: SitaraColors.muted)),
          ),
        ]),
      ),
    );
  }
}

const _monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _shortDate(String ymd) => '${int.parse(ymd.substring(8, 10))} ${_monthsShort[int.parse(ymd.substring(5, 7)) - 1]}';

/// The card the friend receives (4:5). The words are printed on it, so nothing is lost if an app
/// keeps only the picture. "Made in Jupiter's hour" only when that is true.
class WishCardImage extends StatelessWidget {
  const WishCardImage({super.key, required this.width, required this.words, required this.from, required this.footer});
  final double width;
  final String words;
  final String from;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final w = width;
    final size = words.length > 120 ? w * 0.068 : words.length > 70 ? w * 0.08 : w * 0.095;
    return Container(
      width: w,
      height: w * 5 / 4,
      padding: EdgeInsets.fromLTRB(w * 0.1, w * 0.11, w * 0.1, w * 0.08),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(w * 0.06),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [SitaraColors.paper, Color.lerp(SitaraColors.paper, SitaraColors.gold, 0.16)!],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('A GOOD WISH', style: SitaraType.label(w * 0.036, color: SitaraColors.dusk)),
        SizedBox(height: w * 0.06),
        Expanded(child: Text(words, style: SitaraType.display(size), overflow: TextOverflow.fade)),
        if (from.isNotEmpty) Text('from $from', style: SitaraType.body(w * 0.045, color: SitaraColors.inkSoft)),
        SizedBox(height: w * 0.05),
        Row(children: [
          Expanded(child: Text(footer, style: SitaraType.body(w * 0.036, color: SitaraColors.muted))),
          Text('sitara.today', style: SitaraType.body(w * 0.036, color: SitaraColors.muted)),
        ]),
      ]),
    );
  }
}

// ---- Share menu --------------------------------------------------------------------------------

/// The share icon next to your name (6 Dec 2026): send a good wish, find your hour with someone, or
/// share today's card.
Future<void> showShareMenu(BuildContext context, {required String headline, WishBlock? block, String? date}) {
  Analytics.log('share_menu');
  Widget row(BuildContext ctx, String title, String sub, VoidCallback onTap) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        title: Text(title, style: SitaraType.body(17, color: SitaraColors.ink, weight: FontWeight.w500)),
        subtitle: Text(sub, style: SitaraType.body(13, color: SitaraColors.muted)),
        trailing: const Icon(Icons.arrow_forward_rounded, size: 18, color: SitaraColors.muted),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(ctx).pop();
          onTap();
        },
      );
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text('Share', style: SitaraType.display(24)),
          ),
          row(ctx, 'Send a good wish', 'A few kind words on a card, to anyone you like.',
              () => showWishComposer(context, from: 'menu', block: block, date: date)),
          row(ctx, 'Find our hour', 'Ask someone for their birth time, and see the hour you share.',
              () => showInviteComposer(context)),
          row(ctx, "Share today's card", 'My clearest hour today, on a card for your status or story.',
              () => showShareCard(context, headline)),
        ]),
      ),
    ),
  );
}

// ---- People space ------------------------------------------------------------------------------

/// The one space about other people, after your own reading (6 Dec 2026). It shows one thing:
/// nobody added: "See your day with someone you love"; people added: "Your people today" (at most
/// two, chosen with the switches in the people sheet); on a good wish day: the wish card with one
/// line of shared hours under it.
class PeopleSpace extends StatefulWidget {
  const PeopleSpace({super.key, required this.profile, required this.reading, required this.date, required this.nowMin, required this.cityName});
  final ProfileController profile;
  final Reading reading;
  final String date;
  final int nowMin;
  final String cityName;

  @override
  State<PeopleSpace> createState() => _PeopleSpaceState();
}

class _PeopleSpaceState extends State<PeopleSpace> {
  Future<WishCardData?>? _wish;
  Future<List<(Person, String)>>? _shared;
  String _key = '';

  Future<List<(Person, String)>> _loadShared() async {
    final out = <(Person, String)>[];
    for (final f in widget.profile.onToday) {
      final s = await sharedDayFor(widget.profile, f);
      if (s == null) continue;
      if (s.hour != null) {
        out.add((f, s.hourEnd == null ? LocalClock.fromIso(s.hour!).format() : formatSpan(s.hour!, s.hourEnd!)));
      } else if (s.part != null) {
        out.add((f, 'An easier ${s.part}'));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final key = '${widget.date}|${p.people.map((f) => '${f.id}${f.showOnToday}').join(',')}';
    if (key != _key) {
      _key = key;
      _wish = decideWish(p, widget.reading, widget.date, widget.nowMin);
      _shared = _loadShared();
    }
    return FutureBuilder<WishCardData?>(
      future: _wish,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const SizedBox(height: 8);
        final wish = snap.data;
        if (wish != null) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GoodWishCard(
              data: wish,
              nowMin: widget.nowMin,
              cityName: widget.cityName,
              onGone: () => setState(() => _wish = Future.value(null)),
            ),
            if (p.onToday.isNotEmpty) ...[
              const SizedBox(height: 14),
              _OneLine(shared: _shared!),
            ],
          ]);
        }
        if (p.people.isEmpty || p.onToday.isEmpty) {
          return FakeDoorTile(
            id: 'pair_entry',
            title: p.people.isEmpty ? 'See your day with someone you love' : "See everyone's day",
            subtitle: p.people.isEmpty
                ? 'Add a partner, family or a friend and see the hours you share.'
                : 'The people you added, and the hours you share.',
            onTap: (id, title) => showDayForSheet(context),
          );
        }
        return _YourPeople(shared: _shared!);
      },
    );
  }
}

class _YourPeople extends StatelessWidget {
  const _YourPeople({required this.shared});
  final Future<List<(Person, String)>> shared;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<(Person, String)>>(
      future: shared,
      builder: (context, snap) {
        final items = snap.data ?? const [];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your people today', style: SitaraType.display(21)),
          const SizedBox(height: 12),
          if (snap.connectionState == ConnectionState.done && items.isEmpty)
            Text('No shared hours left today.', style: SitaraType.body(15, color: SitaraColors.muted)),
          for (final (f, line) in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Expanded(child: Text('You and ${f.name}', style: SitaraType.body(15.5, color: SitaraColors.ink))),
                Text(line, style: line.startsWith('An ') ? SitaraType.body(15, color: SitaraColors.inkSoft) : SitaraType.display(18, color: SitaraColors.dusk)),
              ]),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: QuietButton(label: "See everyone's day  →", color: SitaraColors.dusk, onPressed: () => showDayForSheet(context)),
          ),
        ]);
      },
    );
  }
}

/// On a good wish day: one line of shared hours under the card.
class _OneLine extends StatelessWidget {
  const _OneLine({required this.shared});
  final Future<List<(Person, String)>> shared;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<(Person, String)>>(
      future: shared,
      builder: (context, snap) {
        final items = snap.data ?? const [];
        if (items.isEmpty) return const SizedBox.shrink();
        final text = items.map((x) => '${x.$1.name} ${x.$2}').join(', ');
        return GestureDetector(
          onTap: () => showDayForSheet(context),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: 'Shared hours today: ', style: SitaraType.body(13.5, color: SitaraColors.muted)),
            TextSpan(text: text, style: SitaraType.body(13.5, color: SitaraColors.inkSoft)),
            TextSpan(text: '. See everyone  →', style: SitaraType.body(13.5, color: SitaraColors.dusk)),
          ])),
        );
      },
    );
  }
}
