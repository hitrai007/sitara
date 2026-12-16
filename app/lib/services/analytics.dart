import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, SocketException;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'engine.dart';
import 'local_store.dart';

/// The app version reported in the `client` event. Keep in step with `version:` in pubspec.yaml
/// (docs/HANDBOOK.md section 14.6); test/app_version_test.dart fails when the two differ.
const kAppVersion = '1.0.5';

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
    // Nothing is stored or sent before consent (1.0.5): the tap on Continue under the consent line
    // on the birth date screen. Someone who quits on the welcome or name screen leaves no event.
    if (LocalStore.instance.consentAt == null) return;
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

  /// A fault on the phone (error plan, 6 Dec 2026). Not linked to the person: the server stores it
  /// without the account id, kept 90 days. `where` and `code` come from fixed lists
  /// (engine/src/server/events.ts, APP_ERROR_WHERE and APP_ERROR_CODES); never pass an error
  /// message, a name or anything typed. Queued like usage events, so offline faults go later.
  static void error(String where, String code, {int? waitS}) {
    log('app_error', {
      'where': where,
      'code': code,
      'platform': Platform.isIOS ? 'ios' : 'android',
      'version': kAppVersion,
      if (_osMajor != null) 'os_major': _osMajor,
      if (waitS != null) 'wait_s': waitS.clamp(0, 600),
    });
  }

  /// "26" from iOS "Version 26.1 (Build ...)", "14" from Android "... 14 ...": the first number.
  static int? get _osMajor {
    try {
      final m = RegExp(r'(\d+)').firstMatch(Platform.operatingSystemVersion);
      final n = m == null ? null : int.tryParse(m.group(1)!);
      return n != null && n >= 1 && n <= 99 ? n : null;
    } catch (_) {
      return null;
    }
  }

  /// The error code for an exception from a network call: no connection, a timeout, or anything
  /// else (the server answered badly). Only the kind is kept, never the message.
  static String codeFor(Object e) {
    final t = e.runtimeType.toString();
    if (e is TimeoutException) return 'timeout';
    if (e is SocketException || t.contains('ClientException') || t.contains('HandshakeException')) return 'offline';
    return 'server_error';
  }

  /// Once per app start: which build is in use.
  static void started() {
    final platform = Platform.isIOS ? 'ios' : 'android';
    log('client', {'platform': platform, 'version': kAppVersion});
    install();
    unawaited(flush());
  }

  /// Once per install: where it came from (services/install_source.dart). Worked out in main.dart on
  /// the first launch; queued at the consent tap on the birth date screen (1.0.5; nothing is logged before it)
  /// and on home start for installs from before v0.9.7 builds had it (they have no source: skipped).
  static void install() {
    final s = LocalStore.instance.installSource;
    if (s == null || LocalStore.instance.installSent || !Engine.on) return;
    try {
      final props = (jsonDecode(s) as Map).cast<String, Object?>();
      log('install', {...props, 'platform': Platform.isIOS ? 'ios' : 'android'});
      LocalStore.instance.installSent = true;
    } catch (_) {
      LocalStore.instance.installSent = true; // unreadable: never retry
    }
  }
}
