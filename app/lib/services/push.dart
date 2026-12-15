import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'analytics.dart';
import 'local_store.dart';

/// Where this phone stands with the daily note.
enum NoteState {
  /// Never said yes, or said yes only to the old "almost ready" card.
  off,

  /// Said yes and the phone allows it: a note arrives at the chosen time.
  on,

  /// Said yes, then chose "Pause daily notes". The time is kept.
  paused,

  /// The phone blocks Sitara's notifications (said "Don't allow", or turned them off later).
  blocked,
}

/// The daily note (4 Dec 2026, mockup design/mockups/daily-note.html).
///
/// The phone never schedules anything itself. It gets a push token from Firebase Cloud Messaging
/// (FCM) and hands it, with the chosen time, to the server (`save_push_device`, in
/// supabase/0007_push.sql). The server's `notify` function sends the note when that time arrives in
/// the person's profile city, using the line the engine already wrote for that day. That way a
/// person who has not opened Sitara for days still gets today's line, never an old one.
///
/// On only when the engine is on (the note needs a server reading) and Firebase is configured at
/// build time (`--dart-define-from-file=config/firebase.json`, see config/firebase.example.json).
/// Without either, the app keeps the honest "almost ready" copy and nothing is sent.
class Push {
  Push._(this._c);
  final SupabaseClient _c;

  static Push? instance;
  static bool get on => instance != null;

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const _iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');

  /// Starts Firebase from the build's config. Never throws and never blocks on the network.
  static Future<void> init(SupabaseClient client, {required bool engineOn}) async {
    if (!engineOn || _apiKey.isEmpty || _projectId.isEmpty || _senderId.isEmpty) return;
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    final appId = ios ? _iosAppId : _androidAppId;
    if (appId.isEmpty) return;
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: ios && _iosApiKey.isNotEmpty ? _iosApiKey : _apiKey,
          appId: appId,
          messagingSenderId: _senderId,
          projectId: _projectId,
          iosBundleId: ios ? 'today.sitara.app' : null,
        ),
      );
      final p = Push._(client);
      instance = p;
      FirebaseMessaging.instance.onTokenRefresh.listen((t) => p._save(token: t));
      // Opened by tapping the note: from cold start, or from the background.
      final first = await FirebaseMessaging.instance.getInitialMessage();
      if (first?.data['kind'] == 'daily_note') p.openedFromNote = true;
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        if (m.data['kind'] == 'daily_note') p.openedFromNote = true;
      });
      unawaited(p.refresh());
    } catch (e) {
      debugPrint('push: Firebase did not start: $e');
    }
  }

  /// True when this launch (or return to the app) came from tapping the daily note. The engine's
  /// `refresh` call reports it as `source: "note_tap"` (docs/server-api.md), then clears it.
  bool openedFromNote = false;

  /// Bumped when the state may have changed, so Settings can redraw.
  final changes = ValueNotifier<int>(0);

  NoteState _state = NoteState.off;
  NoteState get state => _state;

  /// True once this launch has handed the server a working push token (`save_push_device`
  /// succeeded). `profiles.notes_on` is true only while the note is on AND this is true, so the
  /// server never counts a "yes" whose phone could not be registered (13 Dec 2026: 9 of 10 real users
  /// with notes on had no registered phone).
  bool _registered = false;

  String get _platform => defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  /// Re-reads the phone's permission (the person may have changed it in the phone's settings) and
  /// re-sends the token, which Firebase can rotate. Call on launch and when the app comes back.
  Future<void> refresh() async {
    final store = LocalStore.instance;
    try {
      final s = await FirebaseMessaging.instance.getNotificationSettings();
      final allowed = s.authorizationStatus == AuthorizationStatus.authorized ||
          s.authorizationStatus == AuthorizationStatus.provisional;
      if (!store.noteOn) {
        _set(NoteState.off);
      } else if (!allowed) {
        _set(NoteState.blocked);
      } else {
        _set(store.notePaused ? NoteState.paused : NoteState.on);
        await _save();
        unawaited(_syncNotesOn()); // also on unchanged launches, in case an earlier save was missed
      }
    } catch (e) {
      debugPrint('push: refresh failed: $e');
    }
  }

  /// The person said yes. Shows the phone's own prompt (Android 13+ and iPhone; older Android
  /// allows by default), then registers this phone. Returns true when notes are now on.
  Future<bool> enable() async {
    final store = LocalStore.instance;
    try {
      // The note plays Sitara's soft bowl tone, so iPhone asks for sound in the same prompt.
      final s = await FirebaseMessaging.instance.requestPermission(alert: true, badge: false, sound: true);
      final allowed = s.authorizationStatus == AuthorizationStatus.authorized ||
          s.authorizationStatus == AuthorizationStatus.provisional;
      store.noteOn = true; // they said yes; if the phone blocks it, Settings shows "Turn on"
      store.notePaused = false;
      if (!allowed) {
        _set(NoteState.blocked);
        return false;
      }
      _set(NoteState.on);
      // Settings shows "on" because the person said yes and the phone allows it. If registration
      // fails here (on iPhone, Apple's address can arrive late), the token listener and the next
      // launch try again, and notes_on stays false until one succeeds.
      await _save();
      return true;
    } catch (e) {
      debugPrint('push: enable failed: $e');
      return false;
    }
  }

  /// A new time from the time sheet, in minutes after midnight (15 minute steps). Picking a time
  /// means "At a time I pick".
  Future<void> setMinutes(int minutes) async {
    LocalStore.instance.dailyNoteMinutes = minutes;
    LocalStore.instance.noteMode = 'time';
    changes.value++;
    await _save();
  }

  /// "When my good hour starts" (1.0.5): the server sends the note as each day's good hour starts.
  Future<void> setGoodHour() async {
    LocalStore.instance.noteMode = 'hour';
    changes.value++;
    await _save();
  }

  Future<void> setPaused(bool paused) async {
    LocalStore.instance.notePaused = paused;
    if (_state == NoteState.on || _state == NoteState.paused) _set(paused ? NoteState.paused : NoteState.on);
    await _save();
  }

  /// After "Delete my data": the server row went with the account; drop the token too, so this
  /// phone starts clean.
  Future<void> forget() async {
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
    _registered = false;
    _set(NoteState.off);
  }

  void _set(NoteState s) {
    if (_state == s) return;
    _state = s;
    changes.value++;
    unawaited(_syncNotesOn());
  }

  /// `profiles.notes_on` (supabase/0008_on_open.sql): true while the note is on and the phone allows
  /// it. The nightly batch writes tomorrow ahead for people with notes on who opened in the last
  /// 7 days (3 otherwise), so their note has a reading to send. Quietly skipped when there is no
  /// profile row yet or the column does not exist; the next state change or launch tries again.
  Future<void> _syncNotesOn() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await _c.from('profiles').update({'notes_on': _state == NoteState.on && _registered}).eq('user_id', uid);
    } catch (e) {
      debugPrint('push: notes_on not saved: $e');
    }
  }

  /// Sends this phone's token, time and pause setting to the server. Quietly does nothing when
  /// offline or not signed in yet; the next launch tries again. Failures go to the error log
  /// (`app_error`, where `note`) with no account id, so a broken registration is visible.
  Future<void> _save({String? token}) async {
    final store = LocalStore.instance;
    if (!store.noteOn || _c.auth.currentUser == null) return;
    try {
      final t = token ?? await _token();
      if (t == null) {
        Analytics.error('note', 'no_push_token');
        return;
      }
      await _c.rpc('save_push_device', params: {
        'p_token': t,
        'p_platform': _platform,
        'p_minutes': store.dailyNoteMinutes,
        'p_paused': store.notePaused,
        'p_mode': store.noteMode, // needs supabase/0012_build_105.sql (1.0.5)
      });
      if (!_registered) {
        _registered = true;
        unawaited(_syncNotesOn());
      }
    } catch (e) {
      debugPrint('push: save failed: $e');
      Analytics.error('note', Analytics.codeFor(e) == 'server_error' ? 'save_failed' : Analytics.codeFor(e));
    }
  }

  /// The FCM token. On iPhone, Firebase can only make one after Apple has given the phone its APNs
  /// address, which often lands a few seconds after "Allow". Asking straight away throws
  /// (`apns-token-not-set`), and people who never reopen the app were never registered. So wait up
  /// to [apnsWait] for it first. If it still has not come, `onTokenRefresh` saves the token when
  /// Firebase makes it, and the next launch tries again.
  Future<String?> _token() async {
    if (_platform == 'ios') {
      final deadline = DateTime.now().add(apnsWait);
      while (await FirebaseMessaging.instance.getAPNSToken() == null) {
        if (DateTime.now().isAfter(deadline)) return null;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    return FirebaseMessaging.instance.getToken();
  }

  static const apnsWait = Duration(seconds: 15);
}
