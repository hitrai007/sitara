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

  /// On first launch, keep any invite the Play Store install carried (`referrer=invite=...`).
  /// Android only: Play Install Referrer does not exist on iOS, so iPhones skip it.
  static Future<String?> readInstallReferrer() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final d = await PlayInstallReferrer.installReferrer;
      final r = d.installReferrer;
      if (r == null || !r.contains('invite=')) return null;
      return r;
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

  /// Play Store link that carries the invite through install (Play Install Referrer).
  static String playLink(String code, String fromName) {
    final referrer = Uri.encodeComponent('invite=$code&from=${Uri.encodeComponent(fromName)}');
    return 'https://play.google.com/store/apps/details?id=today.sitara.app&referrer=$referrer';
  }

  /// Parses `invite=CODE&from=NAME` (the referrer), or any text containing a Sitara invite link.
  static ({String code, String from})? parse(String text) {
    var t = Uri.decodeFull(text);
    if (t.contains('referrer=')) t = Uri.decodeComponent(t.split('referrer=').last);
    final code = RegExp(r'invite=([a-z0-9]{8,})').firstMatch(t)?.group(1);
    if (code == null) return null;
    final from = RegExp(r'from=([^&\s]+)').firstMatch(t)?.group(1);
    return (code: code, from: from == null ? 'A friend' : Uri.decodeComponent(from));
  }

  /// Called when you tap "Ask <name>": stores your name and birth details under the code.
  static Future<bool> create(String code, String inviterName, Map<String, dynamic> inviterDetails) async {
    final db = _db;
    if (db == null) return false;
    try {
      // Safe to repeat: a code that is already stored is left as it is.
      await db.from('invites').upsert(
        {'code': code, 'inviter_name': inviterName, 'inviter_details': inviterDetails},
        onConflict: 'code',
        ignoreDuplicates: true,
      );
      return true;
    } catch (e) {
      debugPrint('Sitara: invite not stored ($e)');
      return false;
    }
  }

  static Future<({String name, Map<String, dynamic> details})?> get(String code) async {
    final db = _db;
    if (db == null) return null;
    try {
      final rows = await db.rpc('get_invite', params: {'p_code': code}) as List;
      if (rows.isEmpty) return null;
      final r = rows.first as Map<String, dynamic>;
      return (name: r['inviter_name'] as String, details: (r['inviter_details'] as Map).cast<String, dynamic>());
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
