import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/models.dart';
import '../state/profile.dart';
import 'auth.dart';
import 'local_store.dart';

/// The real engine on the server (D83, wired 4 Dec 2026). Contract: docs/server-api.md on the
/// engine branch. The app never computes a chart or a reading itself:
///   1. save the person's own details to their `profiles` row (only theirs, row-level security);
///   2. call the `refresh` Edge Function, which computes the chart and writes today's reading
///      (and tomorrow's after 6pm in their city). It takes 5 to 15 seconds per reading;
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
  String? _savedRow; // the last profile row the server accepted, to skip needless writes
  Future<bool>? _refreshing;

  /// Bumped whenever the cached data changes, so screens reload.
  final generation = ValueNotifier<int>(0);

  bool get busy => _refreshing != null;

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

  static String _ymd(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  bool get hasToday => readings.containsKey(cityToday());

  // ---- server calls ----

  Future<String?> _uid() async {
    await _auth.ensureAnonymousSession();
    return _c.auth.currentUser?.id;
  }

  /// BirthInput (engine/src/natal.ts) from what the person entered.
  static Json birthOf(ProfileController p) {
    String hhmm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    final d = p.dob!;
    final (String precision, String? time, Json? range) = switch (p.timeMode) {
      BirthTimeMode.exact when p.birthTime != null =>
        ('exact', hhmm(p.birthTime!.hour, p.birthTime!.minute), null),
      BirthTimeMode.range when p.birthRange != null => (
          'range',
          null,
          switch (p.birthRange!) {
            BirthTimeRange.morning => {'from': '06:00', 'to': '11:59'},
            BirthTimeRange.afternoon => {'from': '12:00', 'to': '17:59'},
            BirthTimeRange.evening => {'from': '18:00', 'to': '23:59'},
            BirthTimeRange.night => {'from': '00:00', 'to': '05:59'},
          }
        ),
      _ => ('unknown', null, null),
    };
    return {
      'date': _ymd(d),
      'time': time,
      'time_precision': precision,
      'range': range,
      'place': p.birthPlace!.toJson(),
    };
  }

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
      return false;
    }
  }

  /// Asks the server to write today's reading (and tomorrow's after 6pm). Only one at a time: a
  /// second call joins the one already running.
  Future<bool> refresh() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<bool> _refresh() async {
    generation.value++;
    try {
      if (await _uid() == null) return false;
      final res = await _c.functions.invoke('refresh').timeout(const Duration(seconds: 75));
      return res.status == 200;
    } catch (e) {
      debugPrint('Sitara engine: refresh failed ($e)');
      return false;
    } finally {
      generation.value++;
    }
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
      debugPrint('Sitara engine: pull failed ($e)');
      return false;
    }
  }

  /// Makes sure today's reading is on the phone: reads first, and asks the server to write it only
  /// if it is missing. Returns whether today is there now.
  Future<bool> ensureToday([ProfileController? p]) async {
    if (busy) await refresh();
    if (p != null) await save(p); // cheap when nothing changed
    await pull();
    if (hasToday) return true;
    await refresh();
    await pull();
    return hasToday;
  }

  /// Onboarding: save, start the reading, and wait just for the chart (written first, in about a
  /// second), so the Moon sign can be shown while the reading is still being written.
  Future<Json?> startAndWaitForChart(ProfileController p) async {
    clear();
    if (!await save(p)) return null;
    unawaited(refresh());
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
    if (busy) await refresh();
    clear(keepSaved: true);
    // Claim the refresh slot at once, so a screen asking for today waits for the new day instead
    // of reading the old one back.
    _refreshing ??= () async {
      final ok = await save(p) && await _refresh();
      return ok;
    }()
        .whenComplete(() => _refreshing = null);
    await refresh();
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
