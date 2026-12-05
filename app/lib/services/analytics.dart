import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'engine.dart';
import 'local_store.dart';

/// The app version reported in the `client` event. Keep in step with `version:` in pubspec.yaml
/// (the release checklist in docs/HANDBOOK.md section 14.6 says so).
const kAppVersion = '0.9.5';

/// First-party usage counts (6 Dec 2026, docs/analytics.md). Events go to our own Supabase project
/// through the `events` function, never to an analytics company. Only counts and choices: never a
/// name, a birth detail or anything typed. The server keeps only what its whitelist allows
/// (engine/src/server/events.ts), so a field added here and not there is simply dropped.
///
/// Events wait in a small queue on the phone (kept across launches, at most 200) and go in batches:
/// at 20 events, when the app goes to the background, and on the next start.
class Analytics {
  static final _queue = <Map<String, Object?>>[];
  static bool _loaded = false;
  static bool _sending = false;

  static void _load() {
    if (_loaded) return;
    _loaded = true;
    final s = LocalStore.instance.eventQueue;
    if (s == null) return;
    try {
      _queue.insertAll(0, (jsonDecode(s) as List).cast<Map>().map((m) => m.cast<String, Object?>()));
    } catch (_) {}
  }

  static void _save() => LocalStore.instance.eventQueue = _queue.isEmpty ? null : jsonEncode(_queue);

  /// Queues one event. Never throws, never waits.
  static void log(String kind, [Map<String, Object?> props = const {}]) {
    if (!Engine.on) return; // preview builds count nothing
    _load();
    _queue.add({'kind': kind, 'props': props});
    if (_queue.length > 200) _queue.removeRange(0, _queue.length - 200);
    _save();
    if (_queue.length >= 20) unawaited(flush());
  }

  /// Logs `kind` at most once per `key` per calendar day on this phone (for example the deepest
  /// section reached in today's reading).
  static void once(String key, String kind, [Map<String, Object?> props = const {}]) {
    final now = DateTime.now();
    final k = '$key|${now.year}-${now.month}-${now.day}';
    if (_seen.contains(k)) return;
    _seen.add(k);
    log(kind, props);
  }

  static final _seen = <String>{};

  /// Sends the queue. Called on start, on pause and when the queue fills. Keeps the events on failure.
  static Future<void> flush() async {
    _load();
    if (_sending || _queue.isEmpty || !Engine.on) return;
    _sending = true;
    try {
      await Engine.instance!.signedIn();
      while (_queue.isNotEmpty) {
        final batch = _queue.take(50).toList();
        final res = await Supabase.instance.client.functions
            .invoke('events', body: {'events': batch})
            .timeout(const Duration(seconds: 15));
        if (res.status != 200) break;
        _queue.removeRange(0, batch.length);
        _save();
      }
    } catch (e) {
      debugPrint('Sitara analytics: kept for later ($e)');
    } finally {
      _sending = false;
    }
  }

  /// Once per app start: which build is in use.
  static void started() {
    log('client', {'platform': Platform.isIOS ? 'ios' : 'android', 'version': kAppVersion});
    unawaited(flush());
  }
}
