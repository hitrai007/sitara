/// What Sitara says when you pull a screen down to refresh (1.0.3, docs/pair-view.md section 4).
///
/// Readings are written once and never change after you have seen them, so most pulls find nothing
/// new. Instead of a spinner that does nothing, Sitara answers in one calm line. The rules (Hitesh,
/// Fable and Grok, 10 and 11 Dec 2026):
/// - Something that really changed always comes first and never uses up a turn: a friend joined, a
///   new day started, the phone is offline.
/// - Otherwise two lines per visit: the first pull says the reading is the same, the second points
///   somewhere useful (usually the Tomorrow tab). Every pull after that repeats the second line, so
///   there is nothing new to find by pulling again (no slot machine, G1).
/// - One count per visit across every screen (switching tabs does not hand out fresh lines). A visit
///   is the greeting's visit: a launch, or a return after 30 minutes away (LocalStore.openSerial).
/// - A pull within two seconds of the last one does not move on.
/// - Which pair of lines shows depends on the moment (a slower day, late at night, the Tomorrow tab,
///   someone else's day), never on how often you pull. No first person "I". No em dashes.
library;

enum RefreshSpot { today, slow, late, afterMidnight, tomorrow, yesterday, person, pair }

/// The two lines for each moment. "{name}" is the other person's first name.
const refreshLines = <RefreshSpot, List<List<String>>>{
  RefreshSpot.today: [
    ["Still today's reading. It stays the same all day.", "Tomorrow's reading is on the Tomorrow tab, whenever you want it."],
    ['Still the same reading. It stays put all day.', "Tomorrow's reading is on the Tomorrow tab, whenever you want it."],
  ],
  RefreshSpot.slow: [
    ["Same reading. Slow days don't need rushing.", "Tomorrow's reading is on the Tomorrow tab, whenever you want it."],
  ],
  RefreshSpot.late: [
    ["Still today's reading. Tomorrow's is ready, whenever you are.", "Tomorrow's reading is on the Tomorrow tab."],
  ],
  RefreshSpot.afterMidnight: [
    ["This is today's reading, for the day that has just begun.", "Today's reading stays the same all day."],
  ],
  RefreshSpot.tomorrow: [
    ["Tomorrow's reading is ready, and it won't change.", 'Nothing more to check for tomorrow.'],
  ],
  RefreshSpot.yesterday: [
    ["Yesterday's reading stays as it was.", "Today's reading is on the Today tab."],
  ],
  RefreshSpot.person: [
    ["Still {name}'s reading for today. It won't change.", "{name}'s reading for tomorrow is on the Tomorrow tab."],
  ],
  RefreshSpot.pair: [
    ['Still your hour together for today. It won\'t change.', 'Tomorrow\'s hour together is on the Tomorrow tab.'],
  ],
};

/// Lines for things that really changed. They show first and do not use up a turn.
String joinedLine(List<String> names) => '${names.join(' and ')} joined. Your hour together is ready.';
const newDayLine = "A new day has started. This is today's reading.";
const offlineLine = "Can't connect right now. This is the reading you already have.";
const backOnlineLine = 'Back online. Your reading is the same as before.';

/// Which moment a pull on your own day is, from the city's clock (minutes past midnight).
RefreshSpot spotFor({required int day, required bool someoneElse, required int minutes, required bool slowerDay}) {
  if (someoneElse) return RefreshSpot.person;
  if (day > 0) return RefreshSpot.tomorrow;
  if (day < 0) return RefreshSpot.yesterday;
  if (minutes >= 23 * 60) return RefreshSpot.late;
  if (minutes < 4 * 60) return RefreshSpot.afterMidnight;
  return slowerDay ? RefreshSpot.slow : RefreshSpot.today;
}

/// Counts pulls per visit, for the whole app.
class RefreshTalk {
  RefreshTalk._();
  static final instance = RefreshTalk._();

  int _visit = -1;
  int _turn = 0;
  DateTime? _last;

  /// The line for a pull that found nothing new. [visit] is LocalStore.openSerial; [dayNumber]
  /// picks between sets for the same moment, so the choice changes by day, never by pull.
  String next({required RefreshSpot spot, required int visit, required int dayNumber, String name = '', DateTime? now}) {
    final t = now ?? DateTime.now();
    if (visit != _visit) {
      _visit = visit;
      _turn = 0;
    } else if (_last == null || t.difference(_last!) >= const Duration(seconds: 2)) {
      if (_turn < 1) _turn++;
    }
    _last = t;
    final sets = refreshLines[spot]!;
    final line = sets[dayNumber % sets.length][_turn];
    return line.replaceAll('{name}', name);
  }

  /// Tests only.
  void reset() {
    _visit = -1;
    _turn = 0;
    _last = null;
  }
}
