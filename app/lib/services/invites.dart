import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The friend loop's server side (v0.7.0). Tables and rules: `supabase/0001_friend_links.sql`.
/// Every call is best effort: offline or not set up, the app carries on and nothing breaks.
class InviteService {
  static SupabaseClient? get _db {
    try {
      final c = Supabase.instance.client;
      return c.auth.currentSession == null ? null : c;
    } catch (_) {
      return null;
    }
  }

  static bool get available => _db != null;

  /// The whole Play install referrer, read once on first launch: an invite (`invite=CODE&from=NAME`)
  /// or an ad or link's channel tags (`utm_source=...`, services/install_source.dart).
  /// Android only: Play Install Referrer does not exist on iOS, so iPhones skip it.
  static Future<String?> rawInstallReferrer() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final d = await PlayInstallReferrer.installReferrer.timeout(const Duration(seconds: 3));
      return d.installReferrer;
    } catch (_) {
      return null; // not installed from Play (side-loaded APK, emulator)
    }
  }

  /// A random, unguessable invite code.
  static String newCode() {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final r = Random.secure();
    return List.generate(12, (_) => chars[r.nextInt(chars.length)]).join();
  }

  /// Invite codes as the app makes them and sitara.today accepts them.
  static final _codeRe = RegExp(r'^[a-z0-9]{8,32}$');

  /// The first word of a name, at most 40 characters: all a share link carries.
  static String firstName(String name) {
    final w = name.trim().split(RegExp(r'\s+')).first;
    return w.length > 40 ? w.substring(0, 40) : w;
  }

  /// The one link every invite shares (decided 3 Dec 2026): sitara.today sends an Android phone to
  /// Play with the invite in the install referrer, and an iPhone to the App Store after noting the
  /// tap so the app can claim it on first open. With Sitara installed, the link opens the app.
  static String shareLink(String code, String fromName) {
    final f = firstName(fromName);
    return 'https://sitara.today/i/$code${f.isEmpty ? '' : '?f=${Uri.encodeQueryComponent(f)}'}';
  }

  /// The raw form kept in `LocalStore.pendingInvite`, the same shape as the Play install referrer,
  /// so [parse] reads every source the same way.
  static String raw(String code, String from) =>
      from.isEmpty ? 'invite=$code' : 'invite=$code&from=${Uri.encodeComponent(firstName(from))}';

  /// A link that opened the app (`https://sitara.today/i/CODE?f=NAME`) as [raw], or null.
  static String? fromLink(Uri uri) {
    if (uri.scheme != 'https' || (uri.host != 'sitara.today' && uri.host != 'www.sitara.today')) return null;
    final seg = uri.pathSegments.where((x) => x.isNotEmpty).toList();
    if (seg.length != 2 || seg[0] != 'i' || !_codeRe.hasMatch(seg[1])) return null;
    return raw(seg[1], uri.queryParameters['f'] ?? '');
  }

  /// The answer from `POST sitara.today/api/claim` as [raw], or null when nothing matched.
  static String? fromClaim(Object? json) {
    if (json is! Map) return null;
    final code = json['code'];
    if (code is! String || !_codeRe.hasMatch(code)) return null;
    final from = json['from'];
    return raw(code, from is String ? from : '');
  }

  /// iPhone only, first open: asks sitara.today whether an invite link (or, since v0.9.7, a
  /// sitara.today/get link) was tapped on this network in the last hour by a phone with this screen
  /// size and time zone (the App Store drops the link, so this is how it survives install). Returns
  /// the answer as it came (`{code, from}`, `{src}` or `{}`); [fromClaim] reads the invite and
  /// `InstallSource.fromClaim` the channel. One try, 3 seconds, null on any error.
  static Future<Object?> claim({required int sw, required int sh, required String tz}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final req = await client.postUrl(Uri.parse('https://sitara.today/api/claim')).timeout(const Duration(seconds: 3));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'platform': 'ios', 'sw': sw, 'sh': sh, 'tz': tz}));
      final res = await req.close().timeout(const Duration(seconds: 3));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 3));
      return jsonDecode(body);
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Bumped when an invite link opens the app while it runs, so the home screen can ask at once.
  static final linkArrived = ValueNotifier<int>(0);

  /// Parses `invite=CODE&from=NAME` (the referrer), or any text containing a Sitara invite link.
  static ({String code, String from})? parse(String text) {
    var t = Uri.decodeFull(text);
    if (t.contains('referrer=')) t = Uri.decodeComponent(t.split('referrer=').last);
    final code = RegExp(r'invite=([a-z0-9]{8,})').firstMatch(t)?.group(1);
    if (code == null) return null;
    final from = RegExp(r'from=([^&\s]+)').firstMatch(t)?.group(1);
    return (code: code, from: from == null ? 'A friend' : _decode(from));
  }

  /// decodeFull has usually decoded the name already, and Dart refuses to decode text that holds
  /// non-ASCII letters (José), so decode only what is still encoded.
  static String _decode(String s) {
    try {
      return Uri.decodeComponent(s);
    } catch (_) {
      return s;
    }
  }

  /// Called when you send an invite: stores your name and birth details under the code. `story` is
  /// 'birth_time' (asking someone you added for their birth time) or 'new'; `prefill` (story 1 only)
  /// is the birth date and place you typed for them, so they only add the time (6 Dec 2026). The
  /// server clears it when they join, or after 30 days.
  static Future<bool> create(String code, String inviterName, Map<String, dynamic> inviterDetails,
      {String? story, Map<String, dynamic>? prefill}) async {
    final db = _db;
    if (db == null) return false;
    try {
      // Safe to repeat: a code that is already stored is left as it is.
      await db.from('invites').upsert(
        {
          'code': code,
          'inviter_name': inviterName,
          'inviter_details': inviterDetails,
          if (story != null) 'story': story,
          if (prefill != null) 'prefill': prefill,
        },
        onConflict: 'code',
        ignoreDuplicates: true,
      );
      return true;
    } catch (e) {
      debugPrint('Sitara: invite not stored ($e)');
      return false;
    }
  }

  /// The invite as the invited friend sees it: who sent it, their details (for the shared hour),
  /// which story it is, and any pre-filled birth date and place.
  static Future<({String name, Map<String, dynamic> details, String? story, Map<String, dynamic>? prefill})?> get(
      String code) async {
    final db = _db;
    if (db == null) return null;
    try {
      final rows = await db.rpc('get_invite', params: {'p_code': code}) as List;
      if (rows.isEmpty) return null;
      final r = rows.first as Map<String, dynamic>;
      return (
        name: r['inviter_name'] as String,
        details: (r['inviter_details'] as Map).cast<String, dynamic>(),
        story: r['story'] as String?,
        prefill: (r['prefill'] as Map?)?.cast<String, dynamic>(),
      );
    } catch (e) {
      debugPrint('Sitara: invite lookup failed ($e)');
      return null;
    }
  }

  /// The friend says yes: shares their name and details with the inviter.
  static Future<bool> accept(String code, String name, Map<String, dynamic> details) async {
    final db = _db;
    if (db == null) return false;
    try {
      return (await db.rpc('accept_invite', params: {'p_code': code, 'p_name': name, 'p_details': details})) == true;
    } catch (e) {
      debugPrint('Sitara: accept failed ($e)');
      return false;
    }
  }

  /// Links where someone joined from one of your invites.
  static Future<List<Map<String, dynamic>>> joined() async {
    final db = _db;
    if (db == null) return const [];
    try {
      final uid = db.auth.currentUser!.id;
      final rows = await db.from('friend_links').select().eq('inviter', uid);
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Sitara: link sync skipped ($e)');
      return const [];
    }
  }

  /// One-tap delete also removes the invite (and any link) from the server.
  static Future<void> forget(String code) async {
    final db = _db;
    if (db == null) return;
    try {
      await db.from('friend_links').delete().eq('code', code);
      await db.from('invites').delete().eq('code', code);
    } catch (_) {}
  }
}
