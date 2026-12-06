/// Time helpers that respect the contract rule: show times in the city's own zone, exactly as
/// the ISO string says. Never convert with the phone's zone (a traveller's phone can lag).
///
/// `DateTime.parse` would turn '2026-12-01T16:05:00+05:30' into UTC, so we read the local wall
/// clock straight from the string instead.
class LocalClock {
  final int hour; // 0..23, city-local
  final int minute;
  const LocalClock(this.hour, this.minute);

  /// Reads 'YYYY-MM-DDTHH:MM...' and returns the wall-clock time in the string's own offset.
  static LocalClock fromIso(String iso) {
    final t = iso.indexOf('T');
    return LocalClock(int.parse(iso.substring(t + 1, t + 3)), int.parse(iso.substring(t + 4, t + 6)));
  }

  bool get isPm => hour >= 12;
  int get hour12 => hour % 12 == 0 ? 12 : hour % 12;

  /// '4:05pm', or '4pm' on the hour.
  String format() {
    final suffix = isPm ? 'pm' : 'am';
    return minute == 0 ? '$hour12$suffix' : '$hour12:${minute.toString().padLeft(2, '0')}$suffix';
  }
}

/// '4:05 to 5pm', dropping the first am/pm when both share it.
String formatSpan(String startIso, String endIso) {
  final a = LocalClock.fromIso(startIso);
  final b = LocalClock.fromIso(endIso);
  var first = a.format();
  if (a.isPm == b.isPm) first = first.substring(0, first.length - 2);
  return '$first to ${b.format()}';
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// '2026-12-01' to 'Tuesday, 1 December'. Pure calendar maths, no time zone involved.
String formatContractDate(String yyyyMmDd) {
  final d = DateTime.utc(
    int.parse(yyyyMmDd.substring(0, 4)),
    int.parse(yyyyMmDd.substring(5, 7)),
    int.parse(yyyyMmDd.substring(8, 10)),
  );
  return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
}

String formatBirthDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// True when the ISO string's UTC offset matches the phone's current offset. Used only to decide
/// whether to label times with the city; times themselves are never converted.
bool sameOffsetAsPhone(String iso) {
  final m = RegExp(r'([+-])(\d{2}):(\d{2})$').firstMatch(iso);
  if (m == null) return iso.endsWith('Z') && DateTime.now().timeZoneOffset == Duration.zero;
  final mins = int.parse(m.group(2)!) * 60 + int.parse(m.group(3)!);
  final offset = Duration(minutes: m.group(1) == '-' ? -mins : mins);
  return offset == DateTime.now().timeZoneOffset;
}

/// A greeting from the city-local sunrise clock of the reading, not the phone clock.
String greetingFor(int cityHour) {
  if (cityHour < 12) return 'Good morning';
  if (cityHour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// The weekday of a contract date ("Friday").
String weekdayOf(String yyyyMmDd) {
  final d = DateTime.utc(int.parse(yyyyMmDd.substring(0, 4)), int.parse(yyyyMmDd.substring(5, 7)),
      int.parse(yyyyMmDd.substring(8, 10)));
  return _weekdays[d.weekday - 1];
}

/// A contract date moved by whole days ("2026-12-03", 1 gives "2026-12-04").
String shiftContractDate(String yyyyMmDd, int days) {
  final d = DateTime.utc(int.parse(yyyyMmDd.substring(0, 4)), int.parse(yyyyMmDd.substring(5, 7)),
          int.parse(yyyyMmDd.substring(8, 10)))
      .add(Duration(days: days));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}

/// "Today leans towards the people around you. ..." becomes "It leaned towards the people around
/// you." for the Yesterday view. Anything else is left out rather than guessed at.
String? pastTheme(String theme) {
  final m = _lean.firstMatch(theme);
  return m == null ? null : 'It leaned ${m.group(1) ?? ''}towards ${m.group(2)}.';
}

/// Yesterday's line under the question: what we read, in past tense ("We read it as a day that
/// leaned towards the people around you."). Empty when the theme has no clear lean.
String ourReadOfYesterday(String theme) {
  final m = _lean.firstMatch(theme);
  return m == null ? '' : 'We read it as a day that leaned ${m.group(1) ?? ''}towards ${m.group(2)}.';
}

/// "Today leans towards X." and the mind theme's "Today leans inward, towards X." (the second was
/// missed until v0.9.5, which left Yesterday's line blank about one day in five).
final _lean = RegExp(r'^Today leans (inward, )?towards ([^.]+)\.');

/// Day-pointing words follow the tab (6 Dec 2026). A reading is written about its own date, so on
/// the Tomorrow tab its "Today ..." reads "Tomorrow ..." and "than yesterday" (the day before it,
/// which is today) reads "than today". Nothing else in the text changes.
String dayWords(String text, int day) {
  if (day <= 0) return text;
  return text.replaceFirst(RegExp(r'^Today '), 'Tomorrow ').replaceAll(' than yesterday', ' than today');
}
