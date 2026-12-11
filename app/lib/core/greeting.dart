/// The greeting in the name row of your own day.
///
/// 1.0.0 (approved by Hitesh 7 Dec 2026): a quiet hello by the city's clock.
/// 1.0.2 (chosen by Hitesh 9 Dec 2026 after reviews by Fable and Grok; canvas
/// https://claude.ai/artifact/UVenw1vKsXevRJbJ5aX7qw): the greeting first notices the moment (your
/// birthday, your first day, coming back, the good hour, a late or very early open), then on a
/// slower day says "No rush today", and otherwise is the plain hello. It is the first small piece of
/// Sitara's personality. Full rules and the reasons: HANDBOOK 8.3.
///
/// Rules in short:
/// - First match wins, in the order of the checks in [greet].
/// - Plain, simple words. A feeling is never told and never guessed; the only questions are
///   "Up late?", "Still up?" and "Up early?", which are easy to ignore.
/// - The greeting never gives a time, a band or advice, and never says what will happen: the headline
///   keeps the facts. Lighter days get no mood line, because the sky cannot know how a day really
///   feels and "Enjoy today" on a bad day hurts (Hitesh, 9 Dec 2026).
/// - Never "Good night" (it can read as "go away") and never "Welcome back" (it points at the gap).
/// - Rare keeps it warm: at most one capped moment a day, and each capped moment on at most 2 days
///   in any 7 ([capped], enforced by the caller through `allowed`). Then the plain hello.
/// - Where a moment has two lines, the day's number picks one, so the same line never shows two days
///   running.
/// - Everything comes from the phone. No server call, no AI, works offline, costs nothing.
library;

/// What the phone knows about this open, beyond the clock. All optional: with none, the greeting is
/// the plain hello.
class GreetingSignals {
  const GreetingSignals({
    this.birthday = false,
    this.firstToday = false,
    this.inGoodHour = false,
    this.slowerDay = false,
    this.beforeGoodHour = false,
    this.readingKnown = false,
    this.sinceLastOpen,
    this.noRushShownToday = false,
  });

  /// Today (the city's date) is the person's birthday.
  final bool birthday;

  /// The first visit after setup ("Nice to meet you").
  final bool firstToday;

  /// Now is inside today's good hour (the same test that marks NOW and picks the headline).
  final bool inGoodHour;

  /// Today's reading is a slower one (tone careful or rough).
  final bool slowerDay;

  /// Today's good hour has not started yet, or today has none: the headline is still on its "before"
  /// line, so on a slower day the slow part is still ahead or running.
  final bool beforeGoodHour;

  /// Today's reading was on the phone when this greeting was chosen. Without it the mood is unknown,
  /// so no mood line (the greeting never changes in front of you when the reading lands).
  final bool readingKnown;

  /// Time from when the app was last on screen before this open. Null on the very first open.
  final Duration? sinceLastOpen;

  /// "No rush today" already showed today, so it holds for the rest of the slower stretch.
  final bool noRushShownToday;
}

/// One chosen greeting. [line] has the first name; [bare] is the same words without it, for no name
/// or a name too long for one line. [moment] names the rule that picked it ('' for the plain hello).
class Greeting {
  const Greeting(this.line, this.bare, this.moment);
  final String line;
  final String bare;
  final String moment;

  /// A special line: shown in slightly darker ink than the plain hello (greeting first, 9 Dec 2026).
  bool get special => moment.isNotEmpty;
}

const backAfter = Duration(days: 4);

/// Moments that count against the caps (at most 2 days in any 7, and one of these a day).
/// Birthday, New Year, the first visit and coming back are rare by nature and never capped.
const capped = {'good_hour', 'late', 'early', 'no_rush'};

/// [minutes] is the time now in the person's city (minutes past midnight), never the phone's zone.
/// [date] is today's date in the city. [allowed] says whether a capped moment may show now.
Greeting greet(String name,
    {required int minutes,
    required DateTime date,
    GreetingSignals signals = const GreetingSignals(),
    bool Function(String moment)? allowed}) {
  final first = name.trim().isEmpty ? '' : name.trim().split(RegExp(r'\s+')).first;
  Greeting hi(String words, [String moment = '']) =>
      Greeting(first.isEmpty ? words : '$words, $first', words, moment);
  Greeting ask(String words, String moment) => Greeting(first.isEmpty ? '$words?' : '$words, $first?', '$words?', moment);
  bool ok(String m) => allowed?.call(m) ?? true;

  final s = signals;
  final late = minutes >= 23 * 60 || minutes < 4 * 60;
  final second = greetingDay(date, minutes).isOdd;
  final gap = s.sinceLastOpen;
  // The app was last on screen on an earlier day in the city (or never).
  final firstOpenToday = gap == null || gap.inMinutes > minutes;

  if (s.birthday) return hi('Happy birthday', 'birthday');
  if (date.month == 1 && date.day == 1) return hi('Happy New Year', 'new_year');
  if (s.firstToday) return hi('Nice to meet you', 'first');
  if (gap != null && gap >= backAfter) return hi('Good to see you', 'back');
  if (s.inGoodHour && ok('good_hour')) return hi(second ? 'Well timed' : 'Good timing', 'good_hour');
  if (late && ok('late')) return ask(second ? 'Still up' : 'Up late', 'late');
  if (minutes >= 4 * 60 && minutes < 5 * 60 && ok('early')) return ask('Up early', 'early');
  if (s.readingKnown && s.slowerDay && s.beforeGoodHour && minutes >= 4 * 60 && minutes < 17 * 60 &&
      (firstOpenToday || s.noRushShownToday) && ok('no_rush')) {
    return hi('No rush today', 'no_rush');
  }
  return plainHello(first, minutes, date);
}

/// The plain hello (1.0.0 lines; from 11pm to 4am a simple "Hi").
Greeting plainHello(String first, int minutes, DateTime date) {
  final late = minutes >= 23 * 60 || minutes < 4 * 60;
  final part = late ? 3 : (minutes < 12 * 60 ? 0 : (minutes < 17 * 60 ? 1 : 2));
  final second = greetingDay(date, minutes).isOdd;
  final words = late
      ? (first.isEmpty ? 'Hello' : 'Hi')
      : const [
          ['Good morning', 'Morning'],
          ['Good afternoon', 'Hello'],
          ['Good evening', 'Evening'],
        ][part][(part + (second ? 1 : 0)).isOdd ? 1 : 0];
  return Greeting(first.isEmpty ? words : '$words, $first', words, '');
}

/// The day number the greeting belongs to: the night before 4am still belongs to the evening before.
int greetingDay(DateTime date, int minutes) {
  var day = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  if (minutes < 4 * 60) day -= 1;
  return day;
}

/// The part of the day a greeting holds for: 0 morning (4am), 1 afternoon (noon), 2 evening (5pm),
/// 3 late (11pm to 4am).
int greetingPart(int minutes) {
  if (minutes >= 23 * 60 || minutes < 4 * 60) return 3;
  return minutes < 12 * 60 ? 0 : (minutes < 17 * 60 ? 1 : 2);
}

/// Whether a capped moment may show on [day], from the days it already showed: at most 2 days in any
/// 7 for that moment, and only one capped moment a day. [log] maps a moment to the day numbers it
/// showed on.
bool capAllows(String moment, int day, Map<String, List<int>> log) {
  if (!capped.contains(moment)) return true;
  final mine = log[moment] ?? const [];
  if (mine.contains(day)) return true; // already chosen today: it holds
  for (final other in capped) {
    if (other != moment && (log[other] ?? const []).contains(day)) return false;
  }
  return mine.where((d) => d > day - 7 && d < day).toSet().length < 2;
}

/// Today is the birthday of someone born on [dob]. 29 February counts on 28 February in other years.
bool isBirthday(DateTime dob, DateTime today) {
  if (dob.month == today.month && dob.day == today.day) return true;
  final leap = DateTime.utc(today.year, 2, 29).month == 2;
  return dob.month == 2 && dob.day == 29 && !leap && today.month == 2 && today.day == 28;
}
