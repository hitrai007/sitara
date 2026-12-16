import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/content/pairs.dart';
import 'package:sitara/features/people/friend_screen.dart';
import 'package:sitara/features/people/pair_words.dart';

/// Kinder words in "You and Riya" (16 Dec 2026): what it says in every state.
void main() {
  const z = '+05:30';
  DateTime at(String hm) => DateTime.parse('2026-12-16T$hm:00$z');
  PairDay day(String date, List<String> tones, {String? from, String? to, String? suits}) {
    const ids = ['morning', 'afternoon', 'evening'];
    const edges = ['07:00', '12:00', '17:00', '22:00'];
    return PairDay(
      date: date,
      hourStart: from == null ? null : '${date}T$from:00$z',
      hourEnd: to == null ? null : '${date}T$to:00$z',
      suits: suits,
      lane: [
        for (final (i, t) in tones.indexed)
          (id: ids[i], start: '${date}T${edges[i]}:00$z', end: '${date}T${edges[i + 1]}:00$z', word: t, tone: t),
      ],
    );
  }

  PairDay today(List<String> t, {String? from, String? to}) => day('2026-12-16', t, from: from, to: to, suits: 'a walk');
  PairDay tomorrow(List<String> t, {String? from, String? to}) => day('2026-12-17', t, from: from, to: to);
  const mixed = ['easy', 'even', 'slow'];

  test('a shared hour leads: before, during, and its label', () {
    final pd = today(mixed, from: '18:00', to: '19:00');
    final before = pairWords(pd, today: true, at: at('10:00'));
    expect((before.label, before.title, before.line), ('Your hour together', '6 to 7pm', 'Good for a walk.'));
    final during = pairWords(pd, today: true, at: at('18:20'));
    expect((during.label, during.title, during.cardTitle), ('Your hour together', 'Now, until 7pm', 'Now, until 7pm'));
    expect(pairWords(pd, today: true, at: at('18:00')).title, 'Now, until 7pm');
    expect(pairWords(pd, today: false, at: at('18:20')).title, '6 to 7pm', reason: 'the Tomorrow tab never says now');
  });

  test('after the hour: tomorrow\'s hour when there is one, else "Was"', () {
    final pd = today(mixed, from: '10:00', to: '11:00');
    final next = pairWords(pd, today: true, tomorrow: tomorrow(mixed, from: '18:00', to: '19:00'), at: at('11:00'));
    expect(next.title.replaceAll(' ', ' '), 'Tomorrow, 6 to 7pm suits you both.');
    expect(next.line, "Today's hour together has passed.", reason: 'at 11 in the morning today is not complete');
    expect((next.toTomorrow, next.cardTitle), (true, 'Tomorrow, 6 to 7pm'));
    final was = pairWords(pd, today: true, tomorrow: tomorrow(mixed), at: at('13:00'));
    expect((was.title, was.was, was.label), ('Was 10 to 11am', true, 'Your hour together'));
  });

  test('no hour: the best part still ahead', () {
    expect(pairWords(today(mixed), today: true, at: at('09:00')).title, 'The morning suits you both.');
    expect(pairWords(today(mixed), today: true, at: at('13:00')).title, 'A steady afternoon for you both.');
    expect(pairWords(today(mixed), today: true, at: at('18:00')).title, 'A quiet day for you two.');
    final t = pairWords(tomorrow(mixed), today: false, at: at('23:00'));
    expect((t.label, t.cardTitle, t.cardLine), ('Your time together', 'The morning', 'Suits you both tomorrow.'));
  });

  test('the day is over: points to tomorrow', () {
    final pd = today(mixed);
    expect(pairDayOver(pd, today: true, at: at('22:30')), isTrue);
    String title(PairDay? next) => pairWords(pd, today: true, tomorrow: next, at: at('22:30')).title.replaceAll(' ', ' ');
    expect(title(tomorrow(mixed, from: '18:00', to: '19:00')), 'Tomorrow, 6 to 7pm suits you both.');
    expect(title(tomorrow(mixed)), 'Tomorrow morning suits you both.');
    expect(title(tomorrow(['even', 'slow', 'even'])), 'A steady day for you both tomorrow.');
    expect(title(tomorrow(['slow', 'slow', 'slow'])), 'A quiet day for you two tomorrow.');
    expect(title(null), 'Today is complete.');
  });

  test('hour only (joined before 1.0.3): nothing is claimed about the day', () {
    final pd = today([]);
    expect(pairDayOver(pd, today: true, at: at('23:00')), isFalse);
    expect(pairWords(pd, today: true, at: at('09:00')).title, 'Go with the time that works for you both.');
  });

  test('no pair line frames two people by their differences', () {
    for (final a in ['Leo', 'Virgo', 'Gemini', 'Pisces']) {
      for (final b in ['Leo', 'Virgo', 'Gemini', 'Pisces']) {
        expect(pairLine(a, b), isNot(contains('Different')));
      }
    }
  });
}
