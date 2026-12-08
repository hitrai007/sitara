import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'engine.dart';
import 'local_store.dart';
import 'person_days.dart';
import 'push.dart';

/// Notices when this phone's account no longer exists on the server: its data was deleted, and then
/// an old backup of the phone brought the app's data back (build 20, 8 Dec 2026). The phone is then
/// cleared and Sitara opens on the start screen, so "Delete my data" stays true.
///
/// Supabase signs the app out for several reasons and does not say which, so this reads the sign-in
/// answer itself. Only "this sign-in does not exist" counts. Anything else (a busy server, an expired
/// sign-in) keeps the person's details, and Engine saves them again under the new sign-in.
class AccountGone extends http.BaseClient {
  AccountGone([http.Client? inner]) : _inner = inner ?? http.Client();
  final http.Client _inner;

  /// Bumped once the phone has been cleared. Home then goes to the start screen.
  static final cleared = ValueNotifier<int>(0);

  static bool means(int status, String body) {
    if (status < 400 || status >= 500) return false;
    try {
      final j = jsonDecode(body) as Map;
      return const {'refresh_token_not_found', 'user_not_found'}.contains(j['error_code'] ?? j['code']);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final res = await _inner.send(request);
    if (!request.url.path.endsWith('/auth/v1/token') || res.statusCode < 400) return res;
    final bytes = await res.stream.toBytes();
    if (means(res.statusCode, utf8.decode(bytes, allowMalformed: true)) && LocalStore.instance.loadProfile() != null) {
      debugPrint('Sitara: this account is gone, starting fresh');
      await clearPhone();
      cleared.value++;
    }
    return http.StreamedResponse(Stream.value(bytes), res.statusCode,
        contentLength: bytes.length,
        request: res.request,
        headers: res.headers,
        isRedirect: res.isRedirect,
        persistentConnection: res.persistentConnection,
        reasonPhrase: res.reasonPhrase);
  }

  @override
  void close() => _inner.close();

  /// Everything Sitara keeps on this phone. Also used by Delete my data.
  static Future<void> clearPhone() async {
    await LocalStore.instance.clearAll();
    Engine.instance?.clear();
    PersonDays.clear();
    await Push.instance?.forget(); // the server row went with the account (0007, on delete cascade)
  }
}
