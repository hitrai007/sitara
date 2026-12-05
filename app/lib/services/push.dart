import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
      await _save();
      return true;
    } catch (e) {
      debugPrint('push: enable failed: $e');
      return false;
    }
  }

  /// A new time from the time sheet, in minutes after midnight (15 minute steps).
  Future<void> setMinutes(int minutes) async {
    LocalStore.instance.dailyNoteMinutes = minutes;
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
      await _c.from('profiles').update({'notes_on': _state == NoteState.on}).eq('user_id', uid);
    } catch (e) {
      debugPrint('push: notes_on not saved: $e');
    }
  }

  /// Sends this phone's token, time and pause setting to the server. Quietly does nothing when
  /// offline or not signed in yet; the next launch tries again.
  Future<void> _save({String? token}) async {
    final store = LocalStore.instance;
    if (!store.noteOn || _c.auth.currentUser == null) return;
    try {
      if (_platform == 'ios') await FirebaseMessaging.instance.getAPNSToken();
      final t = token ?? await FirebaseMessaging.instance.getToken();
      if (t == null) return;
      await _c.rpc('save_push_device', params: {
        'p_token': t,
        'p_platform': _platform,
        'p_minutes': store.dailyNoteMinutes,
        'p_paused': store.notePaused,
      });
    } catch (e) {
      debugPrint('push: save failed: $e');
    }
  }
}
