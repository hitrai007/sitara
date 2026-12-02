import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

/// Where the app gets charts and readings. Today: bundled mocks. Later: Supabase plus a vendor
/// adapter that fills the same contracts, so nothing above this layer changes.
abstract class SitaraRepository {
  Future<NatalChart> natalChart(String userId);
  Future<DailyContext> dailyContext(String userId, String date);
  Future<Reading> reading(String userId, String date, {bool thirdPerson = false});
  Future<List<Place>> cities();
  Future<TraitBank> traits();
}

class TraitBank {
  final Map<String, ({String nickname, String line})> sun;
  final Map<String, ({String nickname, String line})> moon;
  final Map<String, String> pair;
  const TraitBank(this.sun, this.moon, this.pair);
}

/// Mock personas from mocks/. Five users, 1 to 7 December 2026.
class MockRepository implements SitaraRepository {
  static const personasWithTime = ['u_asha', 'u_rohan', 'u_meera', 'u_james'];
  static const personaNoTime = 'u_priya'; // unknown time, Moon changed sign that day
  static const mockDates = [
    '2026-12-01', '2026-12-02', '2026-12-03', '2026-12-04', '2026-12-05', '2026-12-06', '2026-12-07',
  ];

  final _cache = <String, Json>{};

  Future<Json> _load(String path) async {
    return _cache[path] ??= jsonDecode(await rootBundle.loadString(path)) as Json;
  }

  @override
  Future<NatalChart> natalChart(String userId) async =>
      NatalChart.fromJson(await _load('assets/mocks/natal_$userId.json'));

  @override
  Future<DailyContext> dailyContext(String userId, String date) async =>
      DailyContext.fromJson(await _load('assets/mocks/daily_${userId}_$date.json'));

  @override
  Future<Reading> reading(String userId, String date, {bool thirdPerson = false}) async =>
      Reading.fromJson(await _load('assets/mocks/readings/reading_${userId}_$date.json'), thirdPerson: thirdPerson);

  @override
  Future<List<Place>> cities() async {
    final j = await _load('assets/content/cities.json');
    return [
      for (final c in (j['cities'] as List).cast<Json>())
        Place(
          name: '${c['name']}, ${c['country']}',
          lat: (c['lat'] as num).toDouble(),
          lon: (c['lon'] as num).toDouble(),
          tz: c['tz'] as String,
        ),
    ];
  }

  @override
  Future<TraitBank> traits() async {
    final j = await _load('assets/content/traits.json');
    Map<String, ({String nickname, String line})> read(Json m) => {
          for (final e in m.entries)
            e.key: (nickname: (e.value as Json)['nickname'] as String, line: (e.value as Json)['line'] as String),
        };
    return TraitBank(read(j['sun'] as Json), read(j['moon'] as Json), (j['pair'] as Json).cast<String, String>());
  }

  /// Picks a mock persona for what the user entered. The real app computes the chart instead.
  /// Prefers a persona living in the same time zone as the user's current city, so the
  /// time windows on the home screen look plausible.
  static String personaFor({required DateTime dob, required bool timeKnown, String? currentTz}) {
    if (!timeKnown) return personaNoTime;
    final pool = switch (currentTz) {
      'Asia/Kolkata' => const ['u_asha', 'u_meera'],
      'Europe/London' => const ['u_rohan', 'u_james'],
      _ => personasWithTime,
    };
    return pool[(dob.year * 372 + dob.month * 31 + dob.day) % pool.length];
  }

  static const personaLabel = {
    'u_asha': 'Asha, Bengaluru',
    'u_rohan': 'Rohan, London',
    'u_meera': 'Meera, Delhi',
    'u_james': 'James, London',
    'u_priya': 'Priya, San Jose',
  };

  /// Today's date clamped into the mock range, so the build always has a reading.
  static String mockDateFor(DateTime now) {
    final today = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    if (today.compareTo(mockDates.first) < 0) return mockDates.first;
    if (today.compareTo(mockDates.last) > 0) return mockDates.last;
    return today;
  }
}
