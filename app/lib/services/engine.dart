import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models.dart';
import '../state/profile.dart';
import 'analytics.dart';
import 'auth.dart';
import 'local_store.dart';

/// The real engine on the server (D83, wired 4 Dec 2026). Contract: docs/server-api.md on the
/// engine branch. The app never computes a chart or a reading itself:
///   1. save the person's own details to their `profiles` row (only theirs, row-level security);
///   2. call the `refresh` Edge Function on every open (and for Tomorrow when it is tapped). It
///      answers at once when the day is already written. Otherwise it streams two lines: the
///      engine's facts first (good hour, how each part feels), shown on "Writing your day" right
///      away, then the written reading 5 to 15 seconds later (v0.9.3);
///   3. read `readings` (yesterday, today, tomorrow) and keep them on the phone, so the day opens
///      at once next time and still opens offline.
/// People a user adds by hand never come here (D62): their days stay on the preview data.
///
/// On in every build with Supabase configured, from v0.9.0 (the privacy policy went live on
/// sitara.today on 4 Dec 2026, with the consent line and Delete my data). Turn it off for a test
/// build with `--dart-define=SITARA_SYNC=false`; the app then runs on preview data as in v0.8.0.
class Engine {
  Engine._(this._c, this._auth) {
    _loadCache();
  }

  static const flag = bool.fromEnvironment('SITARA_SYNC', defaultValue: true);

  /// The persona id the UI uses for "my own day from the server".
  static const me = 'me';

  static Engine? instance;
  static bool get on => instance != null;

  static void init(SupabaseClient client, SupabaseAuthService auth) {
    if (flag) instance = Engine._(client, auth);
  }

  /// True when this profile's own day comes from the server (not a person added by hand, and not
  /// someone who updated from an older build and has not agreed to the new consent line yet).
  static bool servesSelf(ProfileController p) => on && p.personaId == me;

  final SupabaseClient _c;
  final SupabaseAuthService _auth;

  Json? natal;
  final readings = <String, Json>{};

  /// The engine's facts for a day still being written (good hour, part feels), by date. Kept in
  /// memory only: they are shown while the words arrive, and the reading replaces them.
  final facts = <String, Json>{};

  /// What went wrong on the last server call, for the calm lines on Today (error plan, 6 Dec 2026):
  /// "offline" (no connection or no answer in time), "server" (the server answered with an error),
  /// or null once a call works again.
  final trouble = ValueNotifier<String?>(null);

  void _failed(String where, Object? e, {int? waitS}) {
    final code = e == null ? 'server_error' : Analytics.codeFor(e);
    trouble.value = code == 'server_error' ? 'server' : 'offline';
    Analytics.error(where, code, waitS: waitS);
  }

  /// True after an edit of the person's own details could not be saved (error plan, 6 Dec 2026).
  /// Home shows "We could not save that just now..." once and sets it back. The details stay on
  /// the phone, and the next open saves them again (ensureToday calls save).
  final saveFailed = ValueNotifier<bool>(false);

  String? _savedRow; // the last profile row the server accepted, to skip needless writes
  final _inflight = <String, Future<bool>>{}; // one refresh per day ("today", "tomorrow")
  DateTime? _lastOpen;

  /// Bumped whenever the cached data changes, so screens reload.
  final generation = ValueNotifier<int>(0);

  bool get busy => _inflight.isNotEmpty;

  /// Whether the last [pull] reached the server (false when it failed, for example offline).
  bool lastPullOk = true;

  void _loadCache() {
    final s = LocalStore.instance.engineCache;
    if (s == null) return;
    try {
      final j = jsonDecode(s) as Json;
      natal = j['natal'] as Json?;
      readings.addAll(((j['readings'] as Json?) ?? const {}).cast<String, Json>());
      _savedRow = j['saved_row'] as String?;
    } catch (_) {}
  }

  void _persist() {
    LocalStore.instance.engineCache = jsonEncode({'natal': natal, 'readings': readings, 'saved_row': _savedRow});
    generation.value++;
  }

  /// Forget everything (after Delete my data, or before new details are written).
  void clear({bool keepSaved = false}) {
    natal = null;
    readings.clear();
    facts.clear();
    if (!keepSaved) _savedRow = null;
    _persist();
  }

  // ---- dates in the person's city ----

  /// The city's UTC offset, read from the newest reading's own times (the server writes every time
  /// in the city's zone). Null before the first reading.
  Duration? get _cityOffset {
    if (readings.isEmpty) return null;
    final newest = readings[(readings.keys.toList()..sort()).last]!;
    final m = RegExp(r'T\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?([+-])(\d{2}):(\d{2})"').firstMatch(jsonEncode(newest));
    if (m == null) return null;
    final mins = int.parse(m.group(2)!) * 60 + int.parse(m.group(3)!);
    return Duration(minutes: m.group(1) == '-' ? -mins : mins);
  }

  /// Today's date in the person's city ("2026-12-04"), never the phone's zone.
  String cityToday() {
    final off = _cityOffset;
    final t = off == null ? DateTime.now() : DateTime.now().toUtc().add(off);
    return _ymd(t);
  }

  /// Minutes past midnight in the person's city, now.
  int cityMinutes() {
    final off = _cityOffset;
    final t = off == null ? DateTime.now() : DateTime.now().toUtc().add(off);
    return t.hour * 60 + t.minute;
  }

  static String _ymd(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  bool get hasToday => readings.containsKey(cityToday());

  String cityTomorrow() => _ymd(DateTime.parse(cityToday()).add(const Duration(days: 1)));

  // ---- server calls ----

  Future<String?> _uid() async {
    await _auth.ensureAnonymousSession();
    return _c.auth.currentUser?.id;
  }

  /// BirthInput (engine/src/natal.ts) from what the person entered.
  static Json birthOf(ProfileController p) => birthFrom(
      dob: p.dob!, timeMode: p.timeMode, birthTime: p.birthTime, range: p.birthRange, place: p.birthPlace!);

  /// BirthInput from birth details, for the user or someone they added (`person`, v0.9.4).
  static Json birthFrom({
    required DateTime dob,
    required BirthTimeMode timeMode,
    required TimeOfDay? birthTime,
    required BirthTimeRange? range,
    required Place place,
  }) {
    String hhmm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    final (String precision, String? time, Json? r) = switch (timeMode) {
      BirthTimeMode.exact when birthTime != null => ('exact', hhmm(birthTime.hour, birthTime.minute), null),
      BirthTimeMode.range when range != null => (
          'range',
          null,
          switch (range) {
            BirthTimeRange.morning => {'from': '06:00', 'to': '11:59'},
            BirthTimeRange.afternoon => {'from': '12:00', 'to': '17:59'},
            BirthTimeRange.evening => {'from': '18:00', 'to': '23:59'},
            BirthTimeRange.night => {'from': '00:00', 'to': '05:59'},
          }
        ),
      _ => ('unknown', null, null),
    };
    return {'date': _ymd(dob), 'time': time, 'time_precision': precision, 'range': r, 'place': place.toJson()};
  }

  /// Makes sure there is a signed-in (anonymous) session, for other server calls.
  Future<void> signedIn() => _uid();

  /// Writes the person's own row. Returns false if offline or the details are incomplete.
  Future<bool> save(ProfileController p) async {
    final consent = LocalStore.instance.consentAt;
    if (consent == null || p.dob == null || p.birthPlace == null || p.currentPlace == null) return false;
    final row = <String, dynamic>{
      'first_name': p.name.trim().isEmpty ? 'Friend' : p.name.trim(),
      'birth': birthOf(p),
      'city': p.currentPlace!.toJson(),
      'consent_at': consent,
    };
    final key = jsonEncode(row);
    if (key == _savedRow) return true;
    try {
      final uid = await _uid();
      if (uid == null) return false;
      // Update first: the app may not touch user_id on an existing row (column grants), so no upsert.
      final updated = await _c.from('profiles').update(row).eq('user_id', uid).select('user_id');
      if ((updated as List).isEmpty) await _c.from('profiles').insert({...row, 'user_id': uid});
      _savedRow = key;
      _persist();
      return true;
    } catch (e) {
      debugPrint('Sitara engine: save failed ($e)');
      Analytics.error('save', Analytics.codeFor(e) == 'server_error' ? 'save_failed' : Analytics.codeFor(e));
      return false;
    }
  }

  /// Asks the server for a day's reading, writing it if needed (docs/server-api.md, v0.9.3).
  /// `day` is "today" or "tomorrow"; `source` says why ("open", "tab", "edit", "note_tap"), which
  /// the server logs. Only one call per day at a time: a second one joins the call already running.
  Future<bool> refresh({String day = 'today', String source = 'open'}) =>
      _inflight[day] ??= _refresh(day, source).whenComplete(() {
        _inflight.remove(day); // a block, not =>: remove returns this same future, which would wait on itself
      });

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  Future<bool> _refresh(String day, String source) async {
    generation.value++;
    final started = DateTime.now();
    int waited() => DateTime.now().difference(started).inSeconds;
    final client = http.Client();
    try {
      if (await _uid() == null) return false;
      // Plain http does not refresh the sign-in the way the Supabase client does: after the app
      // has been idle the saved token has expired and the server answers 401 (seen 5 Dec 2026).
      var session = _c.auth.currentSession;
      if (session != null && session.isExpired) session = (await _c.auth.refreshSession()).session;
      final token = session?.accessToken;
      if (token == null) return false;
      final wait = LocalStore.instance.lastWaitMs;
      final req = http.Request('POST', Uri.parse('$_url/functions/v1/refresh'))
        ..headers.addAll({'Authorization': 'Bearer $token', 'apikey': _key, 'Content-Type': 'application/json'})
        ..body = jsonEncode({'day': day, 'source': source, 'stream': true, if (wait != null) 'wait_ms': wait});
      return await () async {
        final res = await client.send(req);
        if (res.statusCode != 200) {
          debugPrint('Sitara engine: refresh $day answered ${res.statusCode} (${await res.stream.bytesToString()})');
          _failed(day, null, waitS: waited());
          if (res.statusCode == 404 || res.statusCode == 401) await _noProfile();
          return false;
        }
        if (wait != null) LocalStore.instance.lastWaitMs = null;
        // One JSON object per line: {"type":"facts",...} then {"type":"reading",...}. A server
        // without streaming sends one object, with or without the reading; a pull covers that.
        await for (final line in res.stream.transform(utf8.decoder).transform(const LineSplitter())) {
          if (line.trim().isEmpty) continue;
          final m = (jsonDecode(line) as Map).cast<String, dynamic>();
          if (m['type'] == 'error') {
            // The server failed after the facts (it records the reason itself).
            _failed(day, null, waitS: waited());
            return false;
          }
          _take(m);
        }
        trouble.value = null;
        return true;
      }()
          .timeout(const Duration(seconds: 75));
    } catch (e) {
      debugPrint('Sitara engine: refresh $day failed ($e)');
      _failed(day, e, waitS: waited());
      return false;
    } finally {
      client.close();
      generation.value++;
    }
  }

  /// The server has no details for this sign-in although we saved them (build 20). Renewing the
  /// sign-in asks the server whether the account still exists: if not, AccountGone clears the phone.
  /// Otherwise forget what we saved, so [ensureToday] saves the details again.
  Future<void> _noProfile() async {
    if (_savedRow == null) return;
    try {
      await _c.auth.refreshSession();
    } on AuthRetryableFetchException {
      return; // no answer: ask again next time
    } catch (_) {}
    _savedRow = null;
    _persist();
  }

  /// One line of the refresh answer.
  void _take(Json m) {
    final date = m['date'] as String?;
    if (date == null) return;
    final f = (m['facts'] as Map?)?.cast<String, dynamic>();
    final r = (m['reading'] as Map?)?.cast<String, dynamic>();
    if (r != null) {
      facts.remove(date);
      if (jsonEncode(readings[date]) != jsonEncode(r)) {
        readings[date] = r;
        _persist();
      } else {
        generation.value++;
      }
    } else if (f != null && !readings.containsKey(date)) {
      facts[date] = f;
      generation.value++;
    }
  }

  /// Every time the app opens: tell the server (it is also the activity signal), pick up the day if
  /// it changed, and read tomorrow or a rewritten yesterday. At most once a minute.
  /// `source` is "note_tap" when the daily note opened the app (that one is never skipped).
  Future<void> opened({String source = 'open'}) async {
    final now = DateTime.now();
    if (source == 'open' && _lastOpen != null && now.difference(_lastOpen!) < const Duration(minutes: 1)) return;
    _lastOpen = now;
    await refresh(source: source);
    await pull();
  }

  /// Reads the chart and the readings around today. Returns true when something changed.
  Future<bool> pull() async {
    try {
      final uid = await _uid();
      if (uid == null) return false;
      final prof = await _c.from('profiles').select('natal').eq('user_id', uid).maybeSingle();
      final now = DateTime.now();
      final rows = await _c
          .from('readings')
          .select('date, reading')
          .gte('date', _ymd(now.subtract(const Duration(days: 2))))
          .lte('date', _ymd(now.add(const Duration(days: 2))))
          .order('date');
      lastPullOk = true;
      final next = {for (final r in (rows as List).cast<Json>()) r['date'] as String: (r['reading'] as Map).cast<String, dynamic>()};
      final nextNatal = (prof?['natal'] as Map?)?.cast<String, dynamic>();
      final changed = jsonEncode(next) != jsonEncode(readings) || jsonEncode(nextNatal) != jsonEncode(natal);
      if (changed) {
        natal = nextNatal;
        readings
          ..clear()
          ..addAll(next);
        _persist();
      }
      return changed;
    } catch (e) {
      lastPullOk = false;
      debugPrint('Sitara engine: pull failed ($e)');
      trouble.value = Analytics.codeFor(e) == 'server_error' ? 'server' : 'offline';
      return false;
    }
  }

  /// Makes sure today's reading is on the phone: reads first, and asks the server to write it only
  /// if it is missing. Returns whether today is there now.
  Future<bool> ensureToday([ProfileController? p]) async {
    if (_inflight['today'] != null) await _inflight['today'];
    if (p != null) await save(p); // cheap when nothing changed
    if (!hasToday || natal == null) await pull(); // the chart comes only with a pull
    if (hasToday) return true;
    _lastOpen = DateTime.now(); // this call is the open signal
    final had = _savedRow;
    await refresh(source: 'open');
    // The server had lost our details (see _noProfile): save them again, once.
    if (p != null && had != null && _savedRow == null && LocalStore.instance.loadProfile() != null && await save(p)) {
      await refresh(source: 'open');
    }
    if (!hasToday || natal == null) await pull();
    return hasToday;
  }

  /// Tomorrow, when its tab is tapped: written on the spot at any hour (from v0.9.3; before, only
  /// after 6pm in the city). Returns whether it is on the phone now.
  Future<bool> ensureTomorrow() async {
    final date = cityTomorrow();
    if (readings.containsKey(date)) return true;
    await refresh(day: 'tomorrow', source: 'tab');
    if (!readings.containsKey(date)) await pull();
    return readings.containsKey(date);
  }

  /// How long Yesterday waits for a brand-new account's yesterday to be written (1.0.2, build 24).
  static const yesterdayWait = Duration(seconds: 30);

  /// For how long after the consent tap an account counts as brand new, so Yesterday waits for it.
  static const newAccountFor = Duration(minutes: 10);

  /// Yesterday, when its tab is tapped and [date]'s reading is not on the phone (1.0.2, build 24).
  /// Returns whether it is on the phone now.
  ///
  /// Why: on a new person's first call the server writes today, answers, and only then writes
  /// yesterday in the background (`refresh`, the D84 backfill, a few seconds of AI writing). Before
  /// build 24 the phone fetched readings only when today was missing or the app came back to the
  /// front, so on every new install Yesterday said "Your first day with Sitara is today" for the whole
  /// first visit, although the reading was on the server seconds later (Hitesh, 9 Dec 2026).
  ///
  /// Now it always asks the server once. If the account is brand new (consent tapped less than
  /// [newAccountFor] ago) it keeps asking every 2 seconds for up to [yesterdayWait], while the screen
  /// shows "Putting yesterday in words". It stops at once when the server cannot be reached.
  Future<bool> ensureYesterday(String date) async {
    if (readings.containsKey(date)) {
      if (natal == null) await pull(); // the chart comes only with a pull
      return true;
    }
    final consent = DateTime.tryParse(LocalStore.instance.consentAt ?? '');
    final brandNew = consent != null && DateTime.now().toUtc().difference(consent) < newAccountFor;
    return waitForReading(
      has: () => readings.containsKey(date),
      fetch: () async {
        await pull();
        return lastPullOk;
      },
      keepTrying: brandNew,
    );
  }

  /// Onboarding: save, start the reading, and wait just for the chart (written first, in about a
  /// second), so the Moon sign can be shown while the reading is still being written.
  Future<Json?> startAndWaitForChart(ProfileController p) async {
    clear();
    if (!await save(p)) return null;
    unawaited(refresh(source: 'open'));
    final uid = _c.auth.currentUser?.id;
    final until = DateTime.now().add(const Duration(seconds: 40));
    while (DateTime.now().isBefore(until)) {
      try {
        final row = await _c.from('profiles').select('natal').eq('user_id', uid!).maybeSingle();
        final n = (row?['natal'] as Map?)?.cast<String, dynamic>();
        if (n != null) {
          natal = n;
          _persist();
          return n;
        }
      } catch (_) {}
      if (!busy) break; // refresh ended without a chart
      await Future<void>.delayed(const Duration(milliseconds: 1200));
    }
    return natal;
  }

  /// After the person edits their own details: drop the old day and write a new one.
  Future<void> resync(ProfileController p) async {
    await Future.wait(_inflight.values.toList());
    clear(keepSaved: true);
    // Claim today's refresh slot at once, so a screen asking for today waits for the new day
    // instead of reading the old one back. "edit" tells the server to drop today and later days.
    _inflight['today'] = () async {
      if (!await save(p)) {
        saveFailed.value = true;
        return false;
      }
      return await _refresh('today', 'edit');
    }()
        .whenComplete(() {
          _inflight.remove('today');
        });
    await _inflight['today'];
    await pull();
  }

  // ---- contract views for the repository ----

  Reading? reading(String date) => readings[date] == null ? null : Reading.fromJson(readings[date]!);

  /// The UI's DailyContext comes from the reading itself: the Morning part starts at sunrise, and
  /// the city is the person's current city. Nothing else in DailyContext is read by the screens.
  DailyContext? daily(String date) {
    final r = readings[date];
    final saved = _savedRow == null ? null : (jsonDecode(_savedRow!) as Json)['city'] as Json?;
    final city = saved == null ? const Place(name: '', lat: 0, lon: 0, tz: 'UTC') : Place.fromJson(saved);
    if (r == null) return null;
    final h = (r['home'] as Json?) ?? const {};
    final parts = (h['parts'] as List? ?? const []).cast<Json>();
    final morning = parts.where((x) => x['id'] == 'morning').firstOrNull;
    final best = ((h['window_lines'] as Json?) ?? const {})['best'];
    return DailyContext(
      userId: me,
      date: date,
      city: city,
      sunrise: morning?['start'] as String?,
      moonSign: '',
      moonNakshatra: '',
      rahuKaal: null,
      hasWindows: best != null,
    );
  }
}

/// Asks the server ([fetch], which returns whether the server answered) until [has] is true. With
/// [keepTrying] it asks again every [every] for up to [upTo]; without, once. It gives up at once when
/// the server cannot be reached. Returns [has] at the end. Used by [Engine.ensureYesterday].
Future<bool> waitForReading({
  required bool Function() has,
  required Future<bool> Function() fetch,
  required bool keepTrying,
  Duration every = const Duration(seconds: 2),
  Duration upTo = Engine.yesterdayWait,
}) async {
  if (has()) return true;
  final until = DateTime.now().add(upTo);
  while (true) {
    final reached = await fetch();
    if (has()) return true;
    if (!reached || !keepTrying || !DateTime.now().isBefore(until)) return false;
    await Future<void>.delayed(every);
  }
}
