/// The quiet greeting in the name row of your own day (1.0.0, approved by Hitesh 7 Dec 2026).
///
/// [minutes] is the time now in the person's city (minutes past midnight), never the phone's zone.
/// One line is picked per part of the day per day, so it does not change on every open.
/// Never "Good night" (it can read as "go away") and never "Welcome back" (it points at the gap).
/// Late runs from 10pm to 4am and counts as one night, so the line does not flip at midnight.
String greetingFor(String name, {required int minutes, required DateTime date}) {
  final first = name.trim().split(RegExp(r'\s+')).first;
  final late = minutes >= 22 * 60 || minutes < 4 * 60;
  final part = late ? 3 : (minutes < 12 * 60 ? 0 : (minutes < 17 * 60 ? 1 : 2));
  var day = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  if (minutes < 4 * 60) day -= 1;
  final second = (day + part).isOdd;
  if (late) {
    if (first.isEmpty) return second ? 'Your day' : 'Still up?';
    return second ? first : 'Still up, $first?';
  }
  final hello = const [
    ['Good morning', 'Morning'],
    ['Good afternoon', 'Hello'],
    ['Good evening', 'Evening'],
  ][part][second ? 1 : 0];
  return first.isEmpty ? hello : '$hello, $first';
}
