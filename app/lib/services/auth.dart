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
}
