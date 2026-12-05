import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/core/time_format.dart';
import 'package:sitara/core/zodiac.dart';
import 'package:sitara/data/models.dart';
import 'package:sitara/features/home/home_screen.dart';
import 'package:sitara/features/home/ask_sitara.dart';

void main() {
  group('LocalClock', () {
    test('reads the wall clock from the ISO string, not the phone zone', () {
      expect(LocalClock.fromIso('2026-12-01T16:05:00+05:30').format(), '4:05pm');
      expect(LocalClock.fromIso('2026-12-01T07:00:00-08:00').format(), '7am');
      expect(LocalClock.fromIso('2026-12-02T00:08:46+05:30').format(), '12:08am');
    });

    test('formatSpan drops the shared am/pm', () {
      expect(formatSpan('2026-12-01T16:05:00+05:30', '2026-12-01T17:00:00+05:30'), '4:05 to 5pm');
      expect(formatSpan('2026-12-01T11:50:00+00:00', '2026-12-01T12:30:00+00:00'), '11:50am to 12:30pm');
    });

    test('formatContractDate is calendar only', () {
      expect(formatContractDate('2026-12-01'), 'Tuesday, 1 December');
    });
  });

  group('Sun sign', () {
    test('boundaries', () {
      expect(tropicalSunSign(DateTime(1993, 4, 17)), 'Aries');
      expect(tropicalSunSign(DateTime(1999, 3, 10)), 'Pisces');
      expect(tropicalSunSign(DateTime(1990, 12, 22)), 'Capricorn');
      expect(tropicalSunSign(DateTime(1990, 1, 19)), 'Capricorn');
      expect(tropicalSunSign(DateTime(1990, 1, 20)), 'Aquarius');
    });
  });

  group('Mocks parse into the contracts', () {
    final dir = Directory('assets/mocks');

    test('every natal chart', () {
      for (final f in dir.listSync().whereType<File>().where((f) => f.path.contains('natal_'))) {
        final n = NatalChart.fromJson(jsonDecode(f.readAsStringSync()) as Json);
        if (n.timePrecision == TimePrecision.unknown) {
          expect(n.lagnaSign, isNull);
        } else {
          expect(n.moonSign, isNotNull);
        }
      }
    });

    test('the unknown-time persona offers two Moon signs (D43)', () {
      final n = NatalChart.fromJson(jsonDecode(File('assets/mocks/natal_u_priya.json').readAsStringSync()) as Json);
      expect(n.moonIsAmbiguous, isTrue);
      expect(n.moonSignOptions, ['Scorpio', 'Sagittarius']);
    });

    test('every daily context and reading', () {
      for (final f in dir.listSync().whereType<File>().where((f) => f.path.contains('daily_'))) {
        DailyContext.fromJson(jsonDecode(f.readAsStringSync()) as Json);
      }
      final readings = Directory('assets/mocks/readings').listSync().whereType<File>().toList();
      expect(readings.length, 35);
      for (final f in readings) {
        final r = Reading.fromJson(jsonDecode(f.readAsStringSync()) as Json);
        expect(r.headline, isNotEmpty);
        expect(r.areas.length, lessThanOrEqualTo(3), reason: 'only the areas that moved');
        expect(r.chapters.length, anyOf(0, 3));
        if (r.best != null && r.confidence == 'high') {
          // One story per day: the push and the headline share the best hour.
          final t = LocalClock.fromIso(r.best!.window.start).format();
          final hourOnly = t.replaceAll(RegExp(r'(am|pm)$'), '');
          expect(r.headline.contains(hourOnly), isTrue, reason: '${f.path}: headline has the hour');
          expect(r.notification.contains(hourOnly), isTrue, reason: '${f.path}: push has the hour');
        }
        expect(r.headline.contains('—'), isFalse, reason: 'no em dashes in copy');
      }
    });
  });

  test('parts_summary is read and hides nothing when absent (v0.9.1)', () {
    final base = {'parts': [], 'headline': 'x'};
    expect(ReadingV5.fromHome(base).partsSummary, isNull);
    expect(ReadingV5.fromHome({...base, 'parts_summary': 'Even all day'}).partsSummary, 'Even all day');
  });

  test('One small thing switches after dark, and old remedies still show (v0.9.5)', () {
    Reading r(Json home) => Reading.fromJson({'user_id': 'u', 'date': '2026-12-06', 'home': {'headline': 'h', ...home}});
    final day = {'id': 'sun-1', 'planet': 'Sun', 'kind': 'action', 'text': 'Step outside.', 'why': 'w', 'day': true, 'until': '2026-12-06T17:40:00+05:30'};
    final dark = {'id': 'moon-2', 'planet': 'Moon', 'kind': 'action', 'text': 'Drink water.', 'why': 'w'};
    final x = r({'small_thing': day, 'small_thing_after_dark': dark});
    expect(x.smallThingNow(today: true, now: DateTime.parse('2026-12-06T10:00:00+05:30'))!.text, 'Step outside.');
    expect(x.smallThingNow(today: true, now: DateTime.parse('2026-12-06T19:00:00+05:30'))!.text, 'Drink water.');
    expect(x.smallThingNow(today: false, now: DateTime.parse('2026-12-06T19:00:00+05:30'))!.text, 'Step outside.');
    final old = r({'remedies': [{'planet': 'Moon', 'kind': 'water', 'title': 'T', 'text': 'Old.', 'why': 'w'}]});
    expect(old.smallThingNow(today: true)!.title, 'T');
    expect(r({}).smallThingNow(today: true), isNull);
  });

  test('Yesterday reads both theme shapes (v0.9.5)', () {
    expect(ourReadOfYesterday('Today leans towards money. More.'), 'We read it as a day that leaned towards money.');
    expect(ourReadOfYesterday('Today leans inward, towards rest and thought. More.'),
        'We read it as a day that leaned inward, towards rest and thought.');
    expect(pastTheme('Today leans inward, towards rest.'), 'It leaned inward, towards rest.');
    expect(ourReadOfYesterday('Something else.'), '');
  });

  test('a part is slow by its band, not its words (v0.9.3)', () {
    Json part(String feel, [String? band]) =>
        {'id': 'morning', 'name': 'Morning', 'range': '6 to 12', 'start': 's', 'end': 'e', 'feel': feel, 'line': 'l', if (band != null) 'band': band};
    ReadingV5 v(List<Json> parts) => ReadingV5.fromHome({'parts': parts});
    // "Still clear and bright" is easy; its band says so even though the words are new.
    expect(v([part('Still clear and bright', 'good')]).parts.single.hard, isFalse);
    expect(v([part('Still slow', 'careful')]).parts.single.hard, isTrue);
    // Preview data has no band: the words decide.
    expect(v([part('Patchy')]).parts.single.hard, isTrue);
    expect(v([part('Clear')]).parts.single.band, isNull);
    // The Ask Sitara example drops the "Still".
    expect(askExamples(v([part('Still slow and quiet', 'careful')]), const [], 600).first,
        'Why does my morning feel slow?');
  });

  group('Time of opening', () {
    final r = Reading.fromJson(jsonDecode(File('assets/mocks/readings/reading_u_meera_2026-12-04.json').readAsStringSync()) as Json);
    test('before, during and after the good hour (1:03 to 1:55pm)', () {
      expect(hourStateFor(r, 9 * 60), HourState.before);
      expect(hourStateFor(r, 13 * 60 + 20), HourState.during);
      expect(hourStateFor(r, 19 * 60), HourState.after);
    });
    test('after-hour copy exists and keeps the same hour', () {
      expect(r.laterHeadline, contains('1:03pm'));
      expect(r.during, contains('1:55pm'));
    });
  });

  group('v0.5.0 reading layer', () {
    final files = Directory('assets/mocks/readings').listSync().whereType<File>().toList();
    test('every reading has headlines for all three times, parts and at most three areas', () {
      for (final f in files) {
        final r = Reading.fromJson(jsonDecode(f.readAsStringSync()) as Json);
        final v = r.v5!;
        expect(v.headlines.keys.toSet(), {'before', 'during', 'after', 'after_day'}, reason: f.path);
        expect(v.parts.length, inInclusiveRange(3, 4), reason: f.path);
        expect(v.areasNow.length, lessThanOrEqualTo(3), reason: f.path);
        // The evening headline never leads with a past hour.
        expect(v.headlines['after']!.contains('was at'), isFalse, reason: f.path);
        if (v.areasNow.any((a) => a.lean)) expect(v.areasNow.first.lean, isTrue, reason: '${f.path}: positive first');
      }
    });
    test('someone else\'s reading is written about them', () {
      final j = jsonDecode(File('assets/mocks/readings/reading_u_meera_2026-12-04.json').readAsStringSync()) as Json;
      final r = Reading.fromJson(j, thirdPerson: true).personalised('Richa');
      expect(r.v5!.headlines['before'], contains('Richa'));
      expect(r.v5!.headlines['before']!.contains('{name}'), isFalse);
    });
  });
}
