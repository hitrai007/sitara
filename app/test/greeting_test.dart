import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/core/greeting.dart';
import 'package:sitara/features/home/greeting_line.dart';
import 'package:sitara/services/local_store.dart';

/// The contextual greeting (1.0.2, HANDBOOK 8.3, canvas https://claude.ai/artifact/UVenw1vKsXevRJbJ5aX7qw).
void main() {
  final wed = DateTime.utc(2026, 12, 9); // an odd and an even day give the two variants
  final thu = DateTime.utc(2026, 12, 10);
  const name = 'Hitesh Rai';
  int at(int h, [int m = 0]) => h * 60 + m;
  String g(int minutes, {DateTime? date, GreetingSignals s = const GreetingSignals(), String who = name, bool Function(String)? allowed}) =>
      greet(who, minutes: minutes, date: date ?? wed, signals: s, allowed: allowed).line;
  const day = Duration(days: 1);
  const yesterday = GreetingSignals(sinceLastOpen: Duration(hours: 20));

  test('first match wins, in the approved order', () {
    const all = GreetingSignals(
        birthday: true, firstToday: true, inGoodHour: true, slowerDay: true, beforeGoodHour: true, readingKnown: true,
        sinceLastOpen: Duration(days: 5));
    expect(g(at(10), s: all), 'Happy birthday, Hitesh');
    expect(g(at(10), s: const GreetingSignals(firstToday: true, inGoodHour: true, sinceLastOpen: Duration(days: 5))),
        'Nice to meet you, Hitesh');
    // Coming back beats the good hour and the late lines (Grok's review).
    expect(g(at(23, 30), s: const GreetingSignals(inGoodHour: true, sinceLastOpen: Duration(days: 4))), 'Good to see you, Hitesh');
    expect({g(at(14), s: const GreetingSignals(inGoodHour: true)), g(at(14), date: thu, s: const GreetingSignals(inGoodHour: true))},
        {'Good timing, Hitesh', 'Well timed, Hitesh'});
    expect({g(at(23, 30)), g(at(23, 30), date: thu)}, {'Up late, Hitesh?', 'Still up, Hitesh?'});
    expect(g(at(4, 20)), 'Up early, Hitesh?');
    expect(g(at(5, 0)), isNot('Up early, Hitesh?'));
    expect(g(at(1, 1, ), date: DateTime.utc(2027, 1, 1)), 'Happy New Year, Hitesh');
  });

  test('late lines start at 11pm, not 10pm', () {
    expect(g(at(22, 30)), anyOf('Good evening, Hitesh', 'Evening, Hitesh'));
    expect(g(at(23)), anyOf('Up late, Hitesh?', 'Still up, Hitesh?'));
  });

  test('"No rush today" only on a slower day, before the good hour, before 5pm, with the reading known', () {
    const slow = GreetingSignals(slowerDay: true, beforeGoodHour: true, readingKnown: true, sinceLastOpen: Duration(hours: 20));
    expect(g(at(10, 40), s: slow), 'No rush today, Hitesh');
    // After 5pm, after the good hour has started, without the reading, or on a lighter day: the plain hello.
    expect(g(at(17, 30), s: slow), anyOf('Good evening, Hitesh', 'Evening, Hitesh'));
    expect(g(at(10, 40), s: const GreetingSignals(slowerDay: true, readingKnown: true, sinceLastOpen: Duration(hours: 20))),
        anyOf('Good morning, Hitesh', 'Morning, Hitesh'));
    expect(g(at(10, 40), s: const GreetingSignals(slowerDay: true, beforeGoodHour: true, sinceLastOpen: Duration(hours: 20))),
        anyOf('Good morning, Hitesh', 'Morning, Hitesh'));
    expect(g(at(10, 40), s: const GreetingSignals(beforeGoodHour: true, readingKnown: true, sinceLastOpen: Duration(hours: 20))),
        anyOf('Good morning, Hitesh', 'Morning, Hitesh'));
    // A second open the same day keeps it only if it already showed today.
    const again = GreetingSignals(slowerDay: true, beforeGoodHour: true, readingKnown: true, sinceLastOpen: Duration(hours: 2));
    expect(g(at(14), s: again), anyOf('Good afternoon, Hitesh', 'Hello, Hitesh'));
    expect(
        g(at(14),
            s: const GreetingSignals(
                slowerDay: true, beforeGoodHour: true, readingKnown: true, sinceLastOpen: Duration(hours: 2), noRushShownToday: true)),
        'No rush today, Hitesh');
  });

  test('no lighter-day line, ever', () {
    for (var h = 4; h < 23; h++) {
      expect(g(at(h), s: yesterday), isNot(contains('Enjoy')));
    }
  });

  test('no name: the same words without it; bare is always the nameless line', () {
    expect(g(at(23, 30), who: ' '), anyOf('Up late?', 'Still up?'));
    expect(g(at(10), who: '', s: const GreetingSignals(birthday: true)), 'Happy birthday');
    final b = greet('Venkataraghavan', minutes: at(10), date: wed, signals: const GreetingSignals(sinceLastOpen: Duration(days: 9)));
    expect(b.line, 'Good to see you, Venkataraghavan');
    expect(b.bare, 'Good to see you');
    expect(b.special, isTrue);
    expect(greet('A', minutes: at(10), date: wed, signals: yesterday).special, isFalse);
  });

  test('never the banned words', () {
    final lines = <String>{};
    for (final d in [wed, thu]) {
      for (var m = 0; m < 24 * 60; m += 30) {
        for (final s in [
          const GreetingSignals(),
          const GreetingSignals(inGoodHour: true),
          const GreetingSignals(slowerDay: true, beforeGoodHour: true, readingKnown: true),
          const GreetingSignals(sinceLastOpen: Duration(days: 6)),
        ]) {
          lines.add(g(m, date: d, s: s));
        }
      }
    }
    for (final l in lines) {
      expect(l, isNot(matches(RegExp(r'night|Welcome back|again|Long day|\u2014', caseSensitive: false))), reason: l);
    }
  });

  test('caps: each capped moment on at most 2 days in 7, one capped moment a day', () {
    final log = <String, List<int>>{};
    expect(capAllows('late', 100, log), isTrue);
    log['late'] = [98, 99];
    expect(capAllows('late', 100, log), isFalse);
    expect(capAllows('late', 106, log), isTrue); // 98 and 99 are older than 7 days by day 106? 99 > 99: no
    log['late'] = [93, 99];
    expect(capAllows('late', 100, log), isTrue);
    log['late'] = [100];
    expect(capAllows('late', 100, log), isTrue); // already today: it holds
    expect(capAllows('good_hour', 100, log), isFalse); // one capped moment a day
    expect(capAllows('birthday', 100, log), isTrue);
    expect(g(at(23, 30), allowed: (m) => m != 'late'), 'Hi, Hitesh');
  });

  test('birthday on 29 February', () {
    final dob = DateTime(1992, 2, 29);
    expect(isBirthday(dob, DateTime(2027, 2, 28)), isTrue);
    expect(isBirthday(dob, DateTime(2028, 2, 28)), isFalse);
    expect(isBirthday(dob, DateTime(2028, 2, 29)), isTrue);
    expect(isBirthday(DateTime(1990, 12, 9), wed), isTrue);
  });

  group('on the phone', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'visits': 3, 'last_seen_ms': DateTime.now().subtract(const Duration(hours: 20)).millisecondsSinceEpoch});
      await LocalStore.load();
    });

    test('the greeting never changes in front of you when the reading lands', () {
      final first = greetingNow(name: name, dob: null, minutes: at(10, 40), today: wed, readingKnown: false);
      final later = greetingNow(
          name: name, dob: null, minutes: at(10, 41), today: wed, readingKnown: true, slowerDay: true, beforeGoodHour: true);
      expect(later.line, first.line);
      expect(first.special, isFalse);
    });

    test('one greeting per visit: later changes in the day do not swap it', () {
      final a = greetingNow(name: name, dob: null, minutes: at(22, 50), today: wed, readingKnown: true);
      final b = greetingNow(name: name, dob: null, minutes: at(23, 30), today: wed, readingKnown: true, inGoodHour: true);
      expect(b.line, a.line);
      // An overlay (no pause) is not a return, even an hour later.
      final before = LocalStore.instance.openSerial;
      LocalStore.instance.recordOpen(DateTime.now().add(const Duration(hours: 1)));
      expect(LocalStore.instance.openSerial, before);
      // A short trip out of the app is the same visit.
      final serial = LocalStore.instance.openSerial;
      LocalStore.instance.recordLeave();
      LocalStore.instance.recordOpen(DateTime.now().add(const Duration(minutes: 10)));
      expect(LocalStore.instance.openSerial, serial);
    });

    test('a slower morning shows "No rush today" and logs it once', () {
      final a = greetingNow(
          name: name, dob: null, minutes: at(10, 40), today: wed, readingKnown: true, slowerDay: true, beforeGoodHour: true);
      expect(a.line, 'No rush today, Hitesh');
      expect(LocalStore.instance.greetingLog['no_rush'], [greetingDay(wed, at(10, 40))]);
    });

    test('a launch after 20 hours is not "first session", and half a minute later is not a new visit', () {
      expect(LocalStore.instance.firstSession, isFalse);
      expect(LocalStore.instance.sinceLastOpen()!.inHours, 20);
      final serial = LocalStore.instance.openSerial;
      LocalStore.instance.recordLeave();
      LocalStore.instance.recordOpen(DateTime.now().add(const Duration(seconds: 30)));
      expect(LocalStore.instance.openSerial, serial);
      LocalStore.instance.recordLeave();
      LocalStore.instance.recordOpen(DateTime.now().add(day));
      expect(LocalStore.instance.openSerial, serial + 1);
      expect(LocalStore.instance.firstSession, isFalse);
    });
  });

  group('visits count only after setup (build 25)', () {
    test('reopening during setup is not a visit; the first Today is still the first visit', () async {
      SharedPreferences.setMockInitialValues({});
      await LocalStore.load(); // install, setup starts
      expect(LocalStore.instance.visits, 1);
      // Closed and reopened on the date wheel, twice, once after more than 30 minutes.
      LocalStore.instance.recordOpen(DateTime.now().add(const Duration(minutes: 1)));
      await LocalStore.load();
      final p = await SharedPreferences.getInstance();
      await p.setInt('last_seen_ms', DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch);
      await LocalStore.load();
      expect(LocalStore.instance.visits, 1);
      // "Begin": the first visit starts now.
      await p.setString('profile', '{}');
      LocalStore.instance.startFirstVisit();
      expect(LocalStore.instance.visits, 1);
      expect(LocalStore.instance.firstSession, isTrue);
      // Closed and reopened 5 minutes later: still the first visit.
      await LocalStore.load();
      expect(LocalStore.instance.visits, 1);
      expect(LocalStore.instance.firstSession, isTrue);
    });

    test('a launch 30+ minutes after the last visit is the next visit', () async {
      SharedPreferences.setMockInitialValues({
        'profile': '{}',
        'visits': 1,
        'last_seen_ms': DateTime.now().subtract(const Duration(hours: 3)).millisecondsSinceEpoch,
      });
      await LocalStore.load();
      expect(LocalStore.instance.visits, 2);
      expect(LocalStore.instance.firstSession, isFalse);
      // A quick relaunch is the same visit.
      await LocalStore.load();
      expect(LocalStore.instance.visits, 2);
      // A return after 30+ minutes away, without a relaunch, counts too.
      LocalStore.instance.recordLeave();
      LocalStore.instance.recordOpen(DateTime.now().add(const Duration(minutes: 45)));
      expect(LocalStore.instance.visits, 3);
    });
  });
}
