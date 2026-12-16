import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Small flags kept on the phone between launches (v0.6.0). Not the profile itself, which is
/// still in memory until proper storage and sync are built.
class LocalStore {
  LocalStore._(this._p);
  final SharedPreferences? _p;

  static LocalStore _instance = LocalStore._(null);
  static LocalStore get instance => _instance;

  /// Load once at startup and record the launch (a new visit only after setup and at least
  /// [newVisitAfter] away, see [recordOpen]). Never throws.
  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _instance = LocalStore._(p);
      _instance.recordOpen();
    } catch (_) {}
  }

  /// Setup is done when the profile is kept on the phone (`ProfileController.save` writes it only
  /// once onboarded).
  bool get _setUp => _p?.getString('profile') != null;

  /// Setup just finished ("Begin" on the reveal screen): the first visit starts now (1.0.2, build 25).
  /// Launches during setup never count, so a person who closes and reopens the app on the date wheel
  /// still gets "Nice to meet you" and no daily note card on their first Today (Hitesh, 10 Dec 2026:
  /// before, every launch was a visit, setup included).
  void startFirstVisit([DateTime? now]) {
    _prevSeen = null;
    _p?.setInt('visits', 1);
    _p?.setInt('last_seen_ms', (now ?? DateTime.now()).millisecondsSinceEpoch);
  }

  /// A return to the app after at least this long away is a new visit; anything shorter (a reply
  /// on WhatsApp, a permission dialog, the notification shade) is the same visit, so the greeting
  /// stays (Hitesh found it changing within one visit, 9 Dec 2026, when this was one minute).
  static const newVisitAfter = Duration(minutes: 30);

  /// When the person last had the app on screen before this visit (1.0.2, for the greeting: "Good
  /// to see you", the first open of the day). A visit starts with a launch, or a return to the app
  /// at least [newVisitAfter] after leaving it.
  /// On this phone only; Delete my data clears it.
  DateTime? _prevSeen;

  /// Time from when the app was last on screen before this open to [now]. Null on the first open
  /// of this install.
  Duration? sinceLastOpen([DateTime? now]) => _prevSeen == null ? null : (now ?? DateTime.now()).difference(_prevSeen!);

  /// The first visit after install, until the person has been away for [newVisitAfter]: the first
  /// Today after setup ("Nice to meet you").
  bool get firstSession => visits <= 1 && _prevSeen == null;

  /// True after the app really left the screen (paused), until it comes back. A system overlay (the
  /// notification shade, Control Center, a permission prompt, a call banner) only makes the app
  /// inactive, never paused, so it is not a return.
  bool _away = false;

  /// A launch, or a return to the app after it really left the screen.
  void recordOpen([DateTime? now]) {
    final launch = openSerial == 0;
    if (!launch && !_away) return;
    _away = false;
    final t = now ?? DateTime.now();
    final last = _p?.getInt('last_seen_ms');
    if (last == null || t.millisecondsSinceEpoch - last >= newVisitAfter.inMilliseconds) {
      if (last != null) _prevSeen = DateTime.fromMillisecondsSinceEpoch(last);
      openSerial++;
      // Visits count only after setup, by the same rule as the greeting: a launch or return at least
      // 30 minutes after leaving (1.0.2, build 25; before, every launch counted, setup included).
      if (_setUp && last != null) _p?.setInt('visits', visits + 1);
    }
    _p?.setInt('last_seen_ms', t.millisecondsSinceEpoch);
  }

  /// Counts visits in this run of the app, so a greeting chosen on one visit holds until the next.
  int openSerial = 0;

  /// The greeting chosen on this visit, by key (features/home/greeting_line.dart `greetingNow`), so it never changes
  /// in front of you, for example when the reading lands after the greeting showed.
  final Map<String, Object> greetingMemo = {};

  /// Day numbers on which each capped greeting moment showed (core/greeting.dart `capAllows`). Last
  /// 14 days only. On this phone only; Delete my data clears it.
  Map<String, List<int>> get greetingLog {
    final s = _p?.getString('greeting_log');
    if (s == null) return _greetingLog;
    try {
      return {
        for (final e in (jsonDecode(s) as Map<String, dynamic>).entries) e.key: (e.value as List).cast<int>(),
      };
    } catch (_) {
      return _greetingLog;
    }
  }

  Map<String, List<int>> _greetingLog = {}; // without storage (tests)

  void logGreeting(String moment, int day) {
    final log = greetingLog;
    final days = {...?log[moment], day}.where((d) => d > day - 14).toList()..sort();
    log[moment] = days;
    _greetingLog = log;
    _p?.setString('greeting_log', jsonEncode(log));
  }

  /// The app left the screen.
  void recordLeave([DateTime? now]) {
    _away = true;
    _p?.setInt('last_seen_ms', (now ?? DateTime.now()).millisecondsSinceEpoch);
  }

  /// Visits since setup finished: 1 is the first visit (from "Begin" until 30 minutes away). Used by
  /// "Nice to meet you", the daily note card (from visit 2) and the day arc hint (first 3 visits).
  int get visits => _p?.getInt('visits') ?? 1;
  int get notifyAsks => _p?.getInt('notify_asks') ?? 0;
  set notifyAsks(int v) => _p?.setInt('notify_asks', v);
  bool get arcHintSeen => _p?.getBool('arc_hint_seen') ?? false;
  set arcHintSeen(bool v) => _p?.setBool('arc_hint_seen', v);

  /// Daily note time in minutes after midnight in the profile city (default 7am, D30), in 15 minute
  /// steps. Sent to the server with the push token (services/push.dart).
  int get dailyNoteMinutes => _p?.getInt('daily_note_minutes') ?? 7 * 60;
  set dailyNoteMinutes(int v) => _p?.setInt('daily_note_minutes', v);

  /// When the note comes (1.0.5): 'hour' = as that day's good hour starts (7am when it starts before
  /// 7am or at 9pm or later), 'time' = at [dailyNoteMinutes]. Phones that turned the note on before
  /// 1.0.5 stay 'time'. Sent to the server with the push token (save_push_device, p_mode).
  String get noteMode => _p?.getString('note_mode') ?? 'time';
  set noteMode(String v) => _p?.setString('note_mode', v);

  /// The note offer ("Want one short note about your day?") was shown. It is asked once (1.0.5).
  bool get noteOfferShown => _p?.getBool('note_offer_shown') ?? false;
  set noteOfferShown(bool v) => _p?.setBool('note_offer_shown', v);

  /// The person said yes to the real daily note (not just the old "almost ready" card).
  bool get noteOn => _p?.getBool('note_on') ?? false;
  set noteOn(bool v) => _p?.setBool('note_on', v);

  /// "Pause daily notes" in the time sheet. The time is kept.
  bool get notePaused => _p?.getBool('note_paused') ?? false;
  set notePaused(bool v) => _p?.setBool('note_paused', v);

  /// "Your daily note is ready" was shown to someone who said yes to the old card. Once only.
  bool get noteReadyShown => _p?.getBool('note_ready_shown') ?? false;
  set noteReadyShown(bool v) => _p?.setBool('note_ready_shown', v);

  Map<String, dynamic>? loadProfile() {
    final s = _p?.getString('profile');
    return s == null ? null : jsonDecode(s) as Map<String, dynamic>;
  }

  void saveProfile(Map<String, dynamic> j) => _p?.setString('profile', jsonEncode(j));

  Future<void> clearProfile() async => _p?.remove('profile');

  /// "Delete my data": wipes everything kept on this phone (profile, people, check-ins, questions,
  /// hints). The visit count restarts too, so the app behaves like a new install.
  Future<void> clearAll() async {
    _prevSeen = null; // the greeting starts again too ("Nice to meet you")
    greetingMemo.clear();
    _greetingLog = {};
    await _p?.clear();
  }

  /// An invite that arrived with this install (Play Install Referrer or test link), until used.
  String? get pendingInvite => _p?.getString('pending_invite');
  set pendingInvite(String? v) => v == null ? _p?.remove('pending_invite') : _p?.setString('pending_invite', v);

  /// Where this install came from (services/install_source.dart, v0.9.7), as JSON, worked out on the
  /// first launch. [installSent] turns true once the `install` event has been queued.
  String? get installSource => _p?.getString('install_source');
  set installSource(String? v) => v == null ? _p?.remove('install_source') : _p?.setString('install_source', v);
  bool get installSent => _p?.getBool('install_sent') ?? false;
  set installSent(bool v) => _p?.setBool('install_sent', v);

  /// "How did yesterday go?" answers by date (easy, mixed, hard). Kept on the phone only; later a
  /// way to check the engine against how days actually felt.
  String? checkIn(String date) => _p?.getString('checkin_$date');
  void setCheckIn(String date, String v) => _p?.setString('checkin_$date', v);

  /// Questions typed into the Ask Sitara door (coming soon). On the phone only (D12), as a demand
  /// signal for when analytics exist.
  List<String> get askQuestions => _p?.getStringList('ask_questions') ?? const [];
  void addAskQuestion(String q) => _p?.setStringList('ask_questions', [...askQuestions, q]);

  /// When the person agreed to the consent line on the intro (tapping Begin), ISO UTC. The server
  /// refuses to write readings without it (D83).
  /// The day the pair view's meeting last played for this person (1.0.4): once a day per pair.
  String? pairMet(String personId) => _p?.getString('pair_met_$personId');
  void setPairMet(String personId, String date) => _p?.setString('pair_met_$personId', date);

  String? get consentAt => _p?.getString('consent_at');
  set consentAt(String? v) => v == null ? _p?.remove('consent_at') : _p?.setString('consent_at', v);

  /// The real engine's last answers, so the day opens at once and works offline: the birth chart
  /// and the readings by date (JSON). See services/engine.dart.
  /// How long the last open waited for a reading to be written, sent once with the next refresh.
  int? get lastWaitMs => _p?.getInt('last_wait_ms');
  set lastWaitMs(int? v) => v == null ? _p?.remove('last_wait_ms') : _p?.setInt('last_wait_ms', v);

  String? get engineCache => _p?.getString('engine_cache');
  set engineCache(String? v) => v == null ? _p?.remove('engine_cache') : _p?.setString('engine_cache', v);

  /// Usage events waiting to be sent (services/analytics.dart), JSON. Counts only, never names.
  String? get eventQueue => _p?.getString('event_queue');
  set eventQueue(String? v) => v == null ? _p?.remove('event_queue') : _p?.setString('event_queue', v);

  /// The good wish card's memory (features/home/good_wish.dart), JSON: when the last card showed,
  /// whether anyone acted on it, cards in a row with no action, who was named when (by person id),
  /// and today's decision. On this phone only; Delete my data clears it.
  String? get wishState => _p?.getString('wish_state');
  set wishState(String? v) => v == null ? _p?.remove('wish_state') : _p?.setString('wish_state', v);

  /// First day this install was used, for "never in your first 3 days" (set once).
  String get firstDay {
    final s = _p?.getString('first_day');
    if (s != null) return s;
    final now = DateTime.now();
    final d = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _p?.setString('first_day', d);
    return d;
  }

  /// Testing aid, hidden in Settings: show the hints again and treat the next launch as a return visit.
  Future<void> resetHints() async {
    await _p?.setBool('arc_hint_seen', false);
    await _p?.setInt('notify_asks', 0);
    await _p?.setInt('visits', 2);
  }
}
