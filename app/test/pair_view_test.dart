import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/core/refresh_lines.dart';
import 'package:sitara/features/people/friend_screen.dart';

// "You and Riya" and pull to refresh (1.0.3, docs/pair-view.md).
void main() {
  final fx = jsonDecode(File('test/fixtures/pair_days.json').readAsStringSync()) as Map<String, dynamic>;

  test('the server answer reads as a pair day: hour, words, the day together', () {
    final pd = PairDay.fromJson((fx['near'] as Map).cast<String, dynamic>())!;
    expect(pd.hasHour, isTrue);
    expect(pd.suits, isNotEmpty);
    expect(pd.ask, isNotEmpty);
    expect(pd.lane.length, 3);
    for (final p in pd.lane) {
      expect(['Easy for you both', 'Even', 'Slow for you both', 'Still easy', 'Still even', 'Still slow'], contains(p.word));
      expect(['easy', 'even', 'slow'], contains(p.tone));
    }
    // 1.0.4: a part that repeats the one before says "Still ..." (the fixture day has one).
    expect(pd.lane.any((p) => p.word.startsWith('Still ')), isTrue);
    expect(pd.good.length, inInclusiveRange(2, 3));
    expect(pd.easier, isNotEmpty);
    expect(pd.theirStart, isNull, reason: 'same city: one clock');
    expect(pairCardText(pd, today: true), startsWith('A good hour for us today: '));
  });

  test('apart: a call, and the card text uses the friend\'s own clock', () {
    final pd = PairDay.fromJson((fx['far'] as Map).cast<String, dynamic>())!;
    expect(pd.near, isFalse);
    expect(pd.suits, contains('call'));
    expect(pd.theirStart, isNotNull);
    expect(pd.theirCity, 'London');
    expect(pairCardText(pd, today: false), contains('your time'));
    expect(pairCardText(pd, today: false), startsWith('A good hour for us tomorrow: '));
  });

  test('an older server without tone: the colour comes from the words', () {
    expect(laneTone(null, 'Still easy'), 'easy');
    expect(laneTone(null, 'Slow for you both'), 'slow');
    expect(laneTone(null, 'Even'), 'even');
    expect(laneTone('slow', 'Still slow'), 'slow');
  });

  test('a link joined before 1.0.3 (hour only) still reads, with no day lines', () {
    final j = (jsonDecode(jsonEncode(fx['near'])) as Map).cast<String, dynamic>();
    j['words'] = {'suits': 'a long chat', 'ask': 'Catch up?', 'lane': [], 'good': [], 'easier': []};
    final pd = PairDay.fromJson(j)!;
    expect(pd.hasHour, isTrue);
    expect(pd.lane, isEmpty);
    expect(pd.good, isEmpty);
  });

  group('pull to refresh lines', () {
    setUp(RefreshTalk.instance.reset);
    final t0 = DateTime(2026, 12, 11, 9);
    String pull(int s, {int visit = 1, RefreshSpot spot = RefreshSpot.today}) =>
        RefreshTalk.instance.next(spot: spot, visit: visit, dayNumber: 0, name: 'Richa', now: t0.add(Duration(seconds: s)));

    test('two lines per visit, then the second one stays', () {
      final a = pull(0), b = pull(5), c = pull(10), d = pull(20);
      expect(a, refreshLines[RefreshSpot.today]![0][0]);
      expect(b, refreshLines[RefreshSpot.today]![0][1]);
      expect(c, b);
      expect(d, b);
    });

    test('a pull within two seconds does not move on; a new visit starts again', () {
      expect(pull(0), refreshLines[RefreshSpot.today]![0][0]);
      expect(pull(1), refreshLines[RefreshSpot.today]![0][0]);
      expect(pull(9, visit: 2), refreshLines[RefreshSpot.today]![0][0]);
    });

    test('one count across screens: switching to Tomorrow does not hand out a fresh first line', () {
      pull(0);
      expect(pull(5, spot: RefreshSpot.tomorrow), refreshLines[RefreshSpot.tomorrow]![0][1]);
    });

    test('someone else\'s day uses their name', () {
      expect(pull(0, spot: RefreshSpot.person), "Still Richa's reading for today. It won't change.");
    });

    test('the moment decides the lines, by the city clock', () {
      expect(spotFor(day: 0, someoneElse: false, minutes: 10 * 60, slowerDay: false), RefreshSpot.today);
      expect(spotFor(day: 0, someoneElse: false, minutes: 10 * 60, slowerDay: true), RefreshSpot.slow);
      expect(spotFor(day: 0, someoneElse: false, minutes: 23 * 60 + 10, slowerDay: false), RefreshSpot.late);
      expect(spotFor(day: 0, someoneElse: false, minutes: 60, slowerDay: false), RefreshSpot.afterMidnight);
      expect(spotFor(day: 1, someoneElse: false, minutes: 60, slowerDay: false), RefreshSpot.tomorrow);
      expect(spotFor(day: -1, someoneElse: false, minutes: 60, slowerDay: false), RefreshSpot.yesterday);
      expect(spotFor(day: 0, someoneElse: true, minutes: 60, slowerDay: false), RefreshSpot.person);
    });

    test('house rules: no em dash, no first person, every moment has two lines', () {
      final all = [
        for (final sets in refreshLines.values)
          for (final set in sets) ...set,
        joinedLine(['Richa']), newDayLine, offlineLine, backOnlineLine,
      ];
      for (final sets in refreshLines.values) {
        for (final set in sets) {
          expect(set.length, 2);
        }
      }
      for (final l in all) {
        expect(l.contains('—'), isFalse, reason: l);
        expect(RegExp(r"\bI\b|\bI'").hasMatch(l), isFalse, reason: l);
        expect(RegExp(r'up to date|checked again', caseSensitive: false).hasMatch(l), isFalse, reason: l);
      }
    });
  });
}
