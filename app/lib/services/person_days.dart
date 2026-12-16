import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models.dart';
import '../state/profile.dart';
import 'engine.dart';

/// The real day of someone the user added by hand (v0.9.4; docs/server-api.md section 5).
/// Their birth details go to the `person` Edge Function without their name, which works out their
/// yesterday, today and tomorrow plus the hour they share with the user, and stores nothing. Their
/// details stay saved only on this phone (D62). The answer is template wording, so it is instant.
class PersonDays {
  PersonDays._(this.json);
  final Json json;

  /// For tests: the days from a stored server answer.
  @visibleForTesting
  static PersonDays fromJson(Json j) => PersonDays._(j);

  static final _cache = <String, PersonDays>{};
  static final _inflight = <String, Future<PersonDays?>>{};

  /// The engine's three days, indexed -1 (yesterday), 0 (today), 1 (tomorrow).
  Json? _day(int d) {
    final days = (json['days'] as List?)?.cast<Map>() ?? const [];
    final i = d + 1;
    return i < 0 || i >= days.length ? null : days[i].cast<String, dynamic>();
  }

  bool get timeKnown => json['time_known'] as bool? ?? false;

  /// The shared hour came from a joined friend's own chart (their birth time stays with them).
  bool get linked => json['linked'] as bool? ?? false;

  /// The phone sent a joined friend's invite code, but the server has no link for it any more: the
  /// friend tapped Delete my data, which deletes the link with their account (1.0.5). Not set when the
  /// link is there but their chart is missing for a moment.
  bool get linkGone => json['link_gone'] as bool? ?? false;

  String? dateAt(int d) => _day(d)?['date'] as String?;

  /// The reading, already about the person ("{name}" is filled in by `personalised`).
  Reading? reading(int d) {
    final r = (_day(d)?['reading'] as Map?)?.cast<String, dynamic>();
    // No account id is ever sent for them, so the reading has none: give it a placeholder.
    return r == null ? null : Reading.fromJson({'user_id': 'person', ...r});
  }

  /// The same DailyContext the screens read for the user's own day: sunrise is the start of the
  /// Morning part, and the city is where the person is now.
  DailyContext? daily(int d, Place city) {
    final r = (_day(d)?['reading'] as Map?)?.cast<String, dynamic>();
    if (r == null) return null;
    final parts = (((r['home'] as Map?)?['parts'] as List?) ?? const []).cast<Map>();
    final morning = parts.where((x) => x['id'] == 'morning').firstOrNull;
    final best = ((r['home'] as Map?)?['window_lines'] as Map?)?['best'];
    return DailyContext(
      userId: 'person',
      date: _day(d)!['date'] as String,
      city: city,
      sunrise: morning?['start'] as String?,
      moonSign: '',
      moonNakshatra: '',
      rahuKaal: null,
      hasWindows: best != null,
    );
  }

  NatalChart get natal {
    final c = (json['chart'] as Map?)?.cast<String, dynamic>() ?? const {};
    final p = c['time_precision'] as String?;
    return NatalChart(
      userId: 'person',
      timePrecision: switch (p) {
        'exact' => TimePrecision.exact,
        'range' => TimePrecision.range,
        _ => TimePrecision.unknown,
      },
      sunSignTropical: c['sun_sign_tropical'] as String? ?? '',
      moonSign: c['moon_sign'] as String?,
      moonNakshatra: null,
      moonSignOptions: (c['moon_sign_options'] as List?)?.cast<String>(),
      lagnaSign: null,
    );
  }

  /// Today's (0) or tomorrow's (1) shared view: `hour` {start, end} or null, and the parts with
  /// `easy` true when both people have an easy stretch.
  Json? shared(int d) {
    final s = (json['shared'] as List?)?.cast<Map>();
    if (s == null || d < 0 || d >= s.length) return null;
    return s[d].cast<String, dynamic>();
  }

  /// The person's BirthInput and city, as the function takes them. Never the name.
  static Json body(Person f, Place? fallbackCity) => {
        'birth': Engine.birthFrom(
          dob: f.dob,
          // With no birthplace, the time can't be placed either, so it counts as unknown.
          timeMode: f.birthPlace == null ? BirthTimeMode.unknown : f.timeMode,
          birthTime: f.birthPlace == null ? null : f.birthTime,
          range: null,
          place: birthPlaceFor(f, fallbackCity)!,
        ),
        if ((f.currentPlace ?? fallbackCity) != null) 'city': (f.currentPlace ?? fallbackCity)!.toJson(),
        // Joined from your invite (6 Dec 2026): their birth time stays with them, so the server works
        // out the shared hour from their own saved chart. The code proves the link; no name is sent.
        if (f.joined && f.inviteCode != null) 'link': f.inviteCode,
      };

  /// The place their chart is worked out for. The birthplace is optional when you add someone
  /// (6 Dec 2026 fix: a blank one used to stop their day loading at all). Without it we use where
  /// they live now, else your city. With no birth time (always the case here) the place only sets
  /// the time zone the birth date is read in. Someone born in another country than they live in
  /// now can come out a few hours off, which can tip the Moon into the next sign or star on days
  /// near a change: an approximation, so the screen should say which place it used.
  static Place? birthPlaceFor(Person f, Place? fallbackCity) => f.birthPlace ?? f.currentPlace ?? fallbackCity;

  /// Keyed by the details and the phone's date, so an edit or a new day asks again.
  static String _keyFor(Json body) {
    final now = DateTime.now();
    return '${jsonEncode(body)}|${now.year}-${now.month}-${now.day}';
  }

  /// Pull to refresh (1.0.3): drop the saved answer so the next [of] asks the server again.
  static void forget(Person f, {Place? fallbackCity}) {
    if (birthPlaceFor(f, fallbackCity) == null) return;
    _cache.remove(_keyFor(body(f, fallbackCity)));
  }

  /// True when [of] can answer at once, with no wait for the server.
  static bool has(Person f, {Place? fallbackCity}) =>
      birthPlaceFor(f, fallbackCity) != null && _cache.containsKey(_keyFor(body(f, fallbackCity)));

  /// Fetches (or returns the cached) days for this person. Null when offline, not configured, or
  /// there is no place at all to work from.
  ///
  /// With [profile]: a joined friend whose link is gone ([linkGone]) goes back to "added by you" on
  /// this phone, so the screens stop treating a guessed hour as exact (1.0.5, docs/pair-view.md 4c).
  static Future<PersonDays?> of(Person f, {Place? fallbackCity, ProfileController? profile}) {
    if (!Engine.on || birthPlaceFor(f, fallbackCity) == null) return Future.value(null);
    final b = body(f, fallbackCity);
    final key = _keyFor(b);
    final hit = _cache[key];
    if (hit != null) return Future.value(hit);
    return _inflight[key] ??= _fetch(b).then((v) {
      if (v != null) _cache[key] = v;
      if (v != null && profile != null) settleLink(profile, f, v);
      return v;
    }).whenComplete(() {
      _inflight.remove(key);
    });
  }

  /// A joined friend whose link the server no longer has: quietly back to "added by you". The invite
  /// code stays, so if they join again on the same link the friend loop marks them joined again.
  static void settleLink(ProfileController p, Person f, PersonDays d) {
    if (!d.linkGone || !f.joined) return;
    p.update((_) => f.joined = false);
  }

  static Future<PersonDays?> _fetch(Json body) async {
    try {
      await Engine.instance!.signedIn();
      final res = await Supabase.instance.client.functions
          .invoke('person', body: body)
          .timeout(const Duration(seconds: 30));
      final data = res.data;
      if (res.status != 200 || data is! Map || data['ok'] != true) return null;
      return PersonDays._(data.cast<String, dynamic>());
    } catch (e) {
      debugPrint('Sitara person: failed ($e)');
      return null;
    }
  }

  /// After Delete my data.
  static void clear() => _cache.clear();
}
