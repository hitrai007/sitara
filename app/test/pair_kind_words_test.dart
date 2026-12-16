import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/content/pairs.dart';
import 'package:sitara/features/people/friend_screen.dart';

// "You and Riya" never leads with an absence (Hitesh, 16 Dec 2026).
LanePart part(String id, String start, String end, String tone) =>
    (id: id, start: '2026-12-16T$start:00+05:30', end: '2026-12-16T$end:00+05:30', word: tone, tone: tone);

PairDay day({String? from, String? to, List<LanePart> lane = const []}) => PairDay(
      date: '2026-12-16',
      hourStart: from == null ? null : '2026-12-16T$from:00+05:30',
      hourEnd: to == null ? null : '2026-12-16T$to:00+05:30',
      suits: 'a long talk',
      lane: lane,
    );

DateTime at(String hm) => DateTime.parse('2026-12-16T$hm:00+05:30');

final lane = [part('morning', '06:00', '12:00', 'easy'), part('afternoon', '12:00', '17:00', 'even'), part('evening', '17:00', '22:00', 'slow')];

void main() {
  test('an hour still ahead leads, as before', () {
    final h = hourHeadFor(day(from: '18:00', to: '19:00', lane: lane), today: true, now: at('10:00'));
    expect(h.kind, 'ahead');
    expect(h.title, '6 to 7pm');
    expect(h.label, 'Your hour together');
  });

  test('inside the hour: Now, until 7pm', () {
    final h = hourHeadFor(day(from: '18:00', to: '19:00', lane: lane), today: true, now: at('18:20'));
    expect(h.title, 'Now, until 7pm');
  });

  test("after the hour: tomorrow first, today's in grey", () {
    final t = PairDay(date: '2026-12-17', hourStart: '2026-12-17T11:35:00+05:30', hourEnd: '2026-12-17T12:30:00+05:30');
    final h = hourHeadFor(day(from: '18:00', to: '19:00', lane: lane), today: true, tomorrow: t, now: at('20:00'));
    expect(h.kind, 'next');
    expect(h.title, 'Tomorrow, 11:35am to 12:30pm suits you both.');
    expect(h.was, "Today's was 6 to 7pm.");
  });

  test('no shared hour: the easiest part ahead, never "No hour"', () {
    expect(hourHeadFor(day(lane: lane), today: false).title, 'The morning suits you both.');
    expect(hourHeadFor(day(lane: lane), today: true, now: at('13:00')).title, 'A steady afternoon for you both.');
    expect(hourHeadFor(day(lane: lane), today: true, now: at('18:00')).title, 'A quiet day for you two.');
    expect(hourHeadFor(day(lane: lane), today: false).label, 'Your time together');
  });

  test('late at night with no hour: points to tomorrow', () {
    final t = PairDay(date: '2026-12-17', lane: [part('morning', '06:00', '12:00', 'easy')]);
    final h = hourHeadFor(day(lane: lane), today: true, tomorrow: t, now: at('23:40'));
    expect(h.title, 'Tomorrow morning suits you both.');
    expect(h.sub, 'Today is complete.');
  });

  test('tomorrow with nothing easy: the kind of day, never "suits"', () {
    String title(String tone) => hourHeadFor(day(lane: lane), today: true, now: at('23:40'),
        tomorrow: PairDay(date: '2026-12-17', lane: [part('morning', '06:00', '12:00', tone)])).title;
    expect(title('even'), 'A steady day for you both tomorrow.');
    expect(title('slow'), 'A quiet day for you two tomorrow.');
  });

  test('joined before 1.0.3 (hour only): no claim about the day, and not "complete" in the morning', () {
    expect(hourHeadFor(day(), today: true, now: at('09:00')).title, 'Go with the time that works for you both.');
  });

  test('no headline or pair line is negative', () {
    for (final now in ['06:30', '13:00', '18:00', '23:40']) {
      final h = hourHeadFor(day(lane: lane), today: true, now: at(now));
      expect(h.title.startsWith('No '), isFalse);
      expect(h.card, isNot('No single hour'));
    }
    for (final a in ['Aries', 'Cancer', 'Gemini', 'Taurus']) {
      for (final b in ['Leo', 'Scorpio', 'Aquarius', 'Virgo']) {
        expect(pairLine(a, b).contains('Different rhythms'), isFalse);
      }
    }
  });

  test('the rings meet on Tomorrow only when today has no hour still to come', () {
    final withHour = day(from: '18:00', to: '19:00', lane: lane);
    expect(pairMeetsOn(today: true, todayPd: withHour, now: at('10:00')), isTrue);
    expect(pairMeetsOn(today: false, todayPd: withHour, now: at('10:00')), isFalse);
    expect(pairMeetsOn(today: false, todayPd: withHour, now: at('20:00')), isTrue);
    expect(pairMeetsOn(today: false, todayPd: day(lane: lane), now: at('10:00')), isTrue);
  });
}
