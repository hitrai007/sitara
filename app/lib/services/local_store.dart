import 'package:shared_preferences/shared_preferences.dart';

/// Small flags kept on the phone between launches (v0.6.0). Not the profile itself, which is
/// still in memory until proper storage and sync are built.
class LocalStore {
  LocalStore._(this._p);
  final SharedPreferences? _p;

  static LocalStore _instance = LocalStore._(null);
  static LocalStore get instance => _instance;

  /// Load once at startup and count this launch as a visit. Never throws.
  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _instance = LocalStore._(p);
      await p.setInt('visits', (p.getInt('visits') ?? 0) + 1);
    } catch (_) {}
  }

  int get visits => _p?.getInt('visits') ?? 1;
  int get notifyAsks => _p?.getInt('notify_asks') ?? 0;
  set notifyAsks(int v) => _p?.setInt('notify_asks', v);
  bool get arcHintSeen => _p?.getBool('arc_hint_seen') ?? false;
  set arcHintSeen(bool v) => _p?.setBool('arc_hint_seen', v);

  /// Daily note time in minutes after midnight (default 7am). Stored only; nothing is scheduled yet.
  int get dailyNoteMinutes => _p?.getInt('daily_note_minutes') ?? 7 * 60;
  set dailyNoteMinutes(int v) => _p?.setInt('daily_note_minutes', v);

  /// Testing aid, hidden in Settings: show the hints again and treat the next launch as a return visit.
  Future<void> resetHints() async {
    await _p?.setBool('arc_hint_seen', false);
    await _p?.setInt('notify_asks', 0);
    await _p?.setInt('visits', 2);
  }
}
