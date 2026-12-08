import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Accounts (P4 accepted 2 Dec 2026): anonymous by default, with optional Google sign-in so a
/// profile survives a reinstall or a new phone. No login screen at first open (D16).
///
/// The real implementation uses Supabase (anonymous sign-in, then link a Google identity). Until a
/// Supabase project exists, `LocalAuthService` stands in and keeps everything on the device.
abstract class AuthService {
  /// A stable id for this install. Anonymous until linked.
  String get userId;
  bool get isLinked;
  String? get linkedEmail;

  /// Create the anonymous session if there is none. Safe to call on every launch.
  Future<void> ensureAnonymousSession();

  /// Link a Google account to the current anonymous user. Returns false if cancelled or not available.
  Future<bool> linkGoogle();

  /// "Delete my data": removes this account and everything stored with it on the server.
  /// True when the server side is gone (or there never was one); false when it couldn't be reached.
  Future<bool> deleteAccount();
}

class LocalAuthService implements AuthService {
  final String _id = 'local-${DateTime.now().microsecondsSinceEpoch}';

  @override
  String get userId => _id;

  @override
  bool get isLinked => false;

  @override
  String? get linkedEmail => null;

  @override
  Future<void> ensureAnonymousSession() async {}

  /// Not available until Supabase and Google sign-in are configured (see docs/HANDBOOK.md).
  @override
  Future<bool> linkGoogle() async => false;

  @override
  Future<bool> deleteAccount() async => true; // nothing on a server
}

/// Supabase-backed accounts. Every install signs in anonymously on first launch (no screen, D16).
/// Google can be linked later so the account survives a reinstall or a new phone.
///
/// Requires "Allow anonymous sign-ins" in the Supabase dashboard (Authentication, Sign In / Providers).
/// Nothing but the session is sent: birth details stay on the phone until sync is built (D12).
class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);
  final SupabaseClient _client;

  @override
  String get userId => _client.auth.currentUser?.id ?? 'pending';

  @override
  bool get isLinked =>
      _client.auth.currentUser?.identities?.any((i) => i.provider == 'google') ?? false;

  @override
  String? get linkedEmail => isLinked ? _client.auth.currentUser?.email : null;

  Future<void>? _signingIn;

  /// One sign-in at a time: calls that came in together each made an account (build 20).
  @override
  Future<void> ensureAnonymousSession() =>
      _signingIn ??= _signIn().whenComplete(() {
        _signingIn = null;
      });

  Future<void> _signIn() async {
    if (_client.auth.currentSession != null) return;
    try {
      await _client.auth.signInAnonymously();
      debugPrint('Sitara: anonymous session ready');
    } catch (e) {
      // Offline or not enabled yet: the app keeps working locally and tries again next launch.
      debugPrint('Sitara: anonymous sign-in skipped ($e)');
    }
  }

  /// Google needs an OAuth client and the provider switched on in Supabase (see docs/HANDBOOK.md).
  /// Until then this returns false and the app says sign-in is coming.
  @override
  Future<bool> linkGoogle() async => false;

  /// Calls `delete_my_account` (supabase/0003_delete_account.sql), which deletes the auth user and,
  /// by cascade, their invites, friend links and stored birth details. Then a fresh anonymous
  /// session starts, so the app keeps working as a new install.
  @override
  Future<bool> deleteAccount() async {
    if (_client.auth.currentUser == null) return true; // never reached the server: nothing stored
    try {
      await _client.rpc('delete_my_account');
    } catch (e) {
      debugPrint('Sitara: delete failed ($e)');
      return false;
    }
    try {
      await _client.auth.signOut();
    } catch (_) {}
    unawaited(ensureAnonymousSession());
    return true;
  }
}
