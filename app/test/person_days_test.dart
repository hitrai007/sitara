import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/data/models.dart';
import 'package:sitara/services/person_days.dart';
import 'package:sitara/state/profile.dart';

// Someone added with no birth time and no birthplace (Hitesh adding Richa, 6 Dec 2026): their day
// used to load forever because the app never called the server.
void main() {
  final pune = Place(name: 'Pune', lat: 18.52, lon: 73.85, tz: 'Asia/Kolkata');
  final london = Place(name: 'London', lat: 51.5, lon: -0.12, tz: 'Europe/London');
  Person person({Place? born, Place? now, bool timeKnown = false}) => Person(
        id: 'p1',
        name: 'Richa',
        dob: DateTime(1988, 11, 2),
        timeMode: timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown,
        birthTime: timeKnown ? const TimeOfDay(hour: 10, minute: 0) : null,
        birthPlace: born,
        currentPlace: now,
        personaId: 'x',
      );

  test('a blank birthplace falls back to where they live, then your city', () {
    expect(PersonDays.birthPlaceFor(person(), pune), pune);
    expect(PersonDays.birthPlaceFor(person(now: london), pune), london);
    expect(PersonDays.birthPlaceFor(person(born: london), pune), london);
    expect(PersonDays.birthPlaceFor(person(), null), isNull);
  });

  test('without a birthplace the time counts as unknown and no name is sent', () {
    final b = PersonDays.body(person(timeKnown: true), pune);
    final birth = b['birth'] as Map;
    expect(birth['time_precision'], 'unknown');
    expect(birth['time'], isNull);
    expect((birth['place'] as Map)['name'], 'Pune');
    expect(jsonEncode(b).contains('Richa'), isFalse);
  });

  test('the server answer for an unknown-time person reads on every screen', () {
    // Real engine output (engine/src/server/day.ts) for an unknown-time person, saved 6 Dec 2026.
    final j = jsonDecode(File('test/fixtures/person_unknown_time.json').readAsStringSync()) as Map<String, dynamic>;
    final d = PersonDays.fromJson(j);
    for (final i in [-1, 0, 1]) {
      expect(d.reading(i), isNotNull);
      expect(d.daily(i, pune), isNotNull);
      d.reading(i)!.personalised('Richa');
    }
    expect(d.natal.moonSign, isNull);
    expect(d.natal.moonSignOptions, isNotEmpty);
    expect(d.shared(0)?['parts'], isA<List>());
  });
}
