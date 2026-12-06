import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/data/models.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/home/good_wish.dart';
import 'package:sitara/features/people/invite_compose.dart';
import 'package:sitara/features/people/invite_consent.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/state/profile.dart';

// The good wish and the invites (6 Dec 2026, docs/good-wish.md).

Map<String, dynamic> _wish({bool thursday = false}) => {
      'hours': [
        {'start': '2026-12-09T16:08:00+05:30', 'end': '2026-12-09T17:03:00+05:30'},
      ],
      'thursday': thursday,
      'story': {'id': 'S1', 'text': "In Vedic tradition, Jupiter's hour is the hour of blessings and generosity."},
      'persons': [
        {'id': 'P2', 'text': '{name} might like a kind word today.'},
      ],
      'open': {'id': 'O1', 'text': 'Is there someone you would like to send a good wish to today?'},
      'starters': [
        {'id': 'W1', 'tag': 'any', 'text': 'Thinking of you. Sending you a good wish.'},
        {'id': 'W5', 'tag': 'any', 'text': 'Wishing you good things, {name}.'},
        {'id': 'W35', 'tag': 'afternoon', 'text': 'I hope your afternoon is going well.'},
        {'id': 'W40', 'tag': 'evening', 'text': 'I hope your evening is calm.'},
        {'id': 'W51', 'tag': 'night', 'text': 'Sleep well tonight.'},
      ],
    };

Reading _reading(Map<String, dynamic>? wish) => Reading.fromJson({
      'user_id': 'u',
      'date': '2026-12-09',
      'home': {'headline': 'A steady day.', if (wish != null) 'wish': wish},
    });

ProfileController _profile() => ProfileController(MockRepository());

Future<void> _store(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  await LocalStore.load();
}

void main() {
  test('the wish block parses, and {name} is filled only on the card', () {
    final r = _reading(_wish());
    expect(r.wish, isNotNull);
    expect(r.wish!.persons.first.withName('Riya'), 'Riya might like a kind word today.');
    // personalised() puts the user's name into the reading, never into the wish lines.
    expect(r.personalised('Hitesh').wish!.persons.first.text, contains('{name}'));
    // Someone else's day never carries the card.
    expect(Reading.fromJson({'user_id': 'u', 'date': '2026-12-09', 'home': {'headline': 'x', 'wish': _wish()}}, thirdPerson: true).wish, isNull);
  });

  test('starters follow the clock and drop {name} for someone else', () {
    final b = _reading(_wish()).wish!;
    final morning = startersFor(b, 10 * 60, named: false).map((s) => s.id);
    expect(morning, isNot(contains('W35')));
    expect(morning, isNot(contains('W5')));
    final afternoon = startersFor(b, 14 * 60, named: true).map((s) => s.id).toList();
    expect(afternoon.first, 'W35');
    final night = startersFor(b, 21 * 60, named: false).map((s) => s.id);
    expect(night, isNot(contains('W35')));
    expect(startersFor(b, 21 * 60, named: false).length, lessThanOrEqualTo(3));
    // No wish block today: the fallback starters still work.
    expect(startersFor(null, 9 * 60, named: false), isNotEmpty);
  });

  test('the card: not in the first 3 days, Thursdays for the open card, weekly cap, Not today', () async {
    final p = _profile();
    // Day 1 with Sitara: nothing.
    await _store({'consent_at': '2026-12-08T10:00:00Z'});
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-09', 15 * 60), isNull);
    // Day 7, not a Thursday, never had a card: wait (open card prefers Thursdays).
    await _store({'consent_at': '2026-12-02T10:00:00Z'});
    expect(await decideWish(p, _reading(_wish()), '2026-12-09', 15 * 60), isNull);
    // A Thursday: the open card, naming nobody.
    final card = await decideWish(p, _reading(_wish(thursday: true)), '2026-12-09', 15 * 60);
    expect(card, isNotNull);
    expect(card!.person, isNull);
    expect(card.line.id, 'O1');
    // Same day again: the same card. After the hour ends: gone.
    expect((await decideWish(p, _reading(_wish(thursday: true)), '2026-12-09', 15 * 60 + 30))?.line.id, 'O1');
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-09', 17 * 60 + 10), isNull);
    // Within 7 days of the last card: nothing, even on a Thursday.
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-14', 15 * 60), isNull);
    // No suitable hour today: nothing.
    expect(await decideWish(p, _reading(null), '2026-12-20', 15 * 60), isNull);
  });

  test('two ignored cards in a row wait 14 days', () async {
    final p = _profile();
    await _store({'consent_at': '2026-11-01T10:00:00Z'});
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-03', 15 * 60), isNotNull); // card 1, ignored
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-10', 15 * 60), isNotNull); // card 2, ignored
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-17', 15 * 60), isNull); // 7 days: backing off
    expect(await decideWish(p, _reading(_wish(thursday: true)), '2026-12-24', 15 * 60), isNotNull); // 14 days
  });

  test('invite messages follow the two stories, with the stale-hour rule', () {
    final one = inviteMessage(story: 'birth_time', friendName: 'Riya', link: 'L', mine: null);
    expect(one, startsWith('Hi Riya, '));
    expect(one, contains('I added your birth date'));
    expect(one, endsWith('L'));
    const hour = TimeWindow('2026-12-09T16:40:00+05:30', '2026-12-09T17:35:00+05:30');
    final two = inviteMessage(story: 'new', link: 'L', mine: (when: 'tomorrow', hour: hour, city: 'Pune'));
    expect(two, contains('My good hour tomorrow is 4:40 to 5:35pm.'));
    expect(two, contains("I won't see your birth time."));
    final noHour = inviteMessage(story: 'new', link: 'L', mine: null);
    expect(noHour, isNot(contains('My good hour')));
    for (final m in [one, two, noHour]) {
      expect(m.contains('—'), isFalse); // no em dashes
    }
  });

  test('joining never sends the birth time', () {
    final p = _profile()
      ..dob = DateTime(1993, 4, 2)
      ..timeMode = BirthTimeMode.exact
      ..birthTime = const TimeOfDay(hour: 6, minute: 30);
    final d = joinerDetails(p);
    expect(d['time'], isNull);
    expect(d['timeMode'], 'unknown');
    expect(d['dob'], isNotNull);
  });

  test('the first two people added start on Today', () {
    final p = _profile();
    for (final n in ['Riya', 'Mum', 'Kabir']) {
      p.addPerson(Person(id: n, name: n, dob: DateTime(1990), timeMode: BirthTimeMode.unknown, personaId: 'x'));
    }
    expect(p.onToday.map((f) => f.name), ['Riya', 'Mum']);
    expect(p.people.last.showOnToday, isFalse);
  });
}
