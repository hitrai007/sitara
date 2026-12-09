import 'package:flutter/material.dart';

import '../../core/greeting.dart';
import '../../core/theme.dart';
import '../../services/local_store.dart';

/// Picks your own Today's greeting for this open (1.0.2, HANDBOOK 8.3), from what the phone knows.
///
/// - One greeting per visit ([LocalStore.greetingMemo], keyed by visit and date): it never changes
///   within a visit, whatever happens meanwhile (switching tabs, the reading landing after the writing
///   view, the good hour starting, 11pm passing). A new visit, or a new day while the app is open,
///   picks again (Hitesh, 9 Dec 2026).
/// - Capped moments are checked against [LocalStore.greetingLog] and logged when they show.
/// - [inGoodHour], [slowerDay] and [beforeGoodHour] come from the same reading and hour state that pick
///   the headline, so the two never disagree. Pass [readingKnown] false from the writing view.
Greeting greetingNow({
  required String name,
  required DateTime? dob,
  required int minutes,
  required DateTime today,
  required bool readingKnown,
  bool inGoodHour = false,
  bool slowerDay = false,
  bool beforeGoodHour = false,
  LocalStore? storeOverride,
}) {
  final store = storeOverride ?? LocalStore.instance;
  final day = greetingDay(today, minutes);
  final key = '${store.openSerial}|${today.year}-${today.month}-${today.day}|$name';
  final kept = store.greetingMemo[key];
  if (kept is Greeting) return kept;
  final log = store.greetingLog;
  final g = greet(name,
      minutes: minutes,
      date: today,
      signals: GreetingSignals(
        birthday: dob != null && isBirthday(dob, today),
        firstToday: store.firstSession,
        inGoodHour: inGoodHour,
        slowerDay: slowerDay,
        beforeGoodHour: beforeGoodHour,
        readingKnown: readingKnown,
        sinceLastOpen: store.sinceLastOpen(),
        noRushShownToday: (log['no_rush'] ?? const []).contains(day),
      ),
      allowed: (m) => capAllows(m, day, log));
  if (capped.contains(g.moment)) store.logGreeting(g.moment, day);
  store.greetingMemo[key] = g;
  return g;
}

/// The greeting's words in the name row: one line, first name only. If the line would not fit, the
/// name is dropped rather than cut ("Good to see you" instead of "Good to see you, Venkatarag…").
/// Special lines are a shade darker than the plain hello, same size (greeting first, 9 Dec 2026).
class GreetingText extends StatelessWidget {
  const GreetingText(this.greeting, {super.key, this.reserve = 0});
  final Greeting greeting;

  /// Room kept beside the words (the chevron).
  final double reserve;

  static TextStyle styleFor(Greeting g) =>
      SitaraType.body(15, color: g.special ? SitaraColors.inkSoft : SitaraColors.muted);

  @override
  Widget build(BuildContext context) {
    final style = styleFor(greeting);
    return LayoutBuilder(builder: (context, c) {
      var words = greeting.line;
      if (c.maxWidth.isFinite) {
        final tp = TextPainter(
          text: TextSpan(text: words, style: style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: double.infinity);
        if (tp.width > c.maxWidth - reserve) words = greeting.bare;
      }
      return Text(words, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    });
  }
}
