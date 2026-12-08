import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/services/account_gone.dart';
import 'package:sitara/services/local_store.dart';

// A deleted account never comes back from a backup (build 20, docs/HANDBOOK.md 8.5).
void main() {
  Future<http.Response> ask(int status, String body, {String path = '/auth/v1/token'}) =>
      AccountGone(MockClient((_) async => http.Response(body, status))).post(Uri.parse('https://x.test$path'));
  const gone = '{"code":400,"error_code":"refresh_token_not_found","msg":"Invalid Refresh Token"}';

  setUp(() async {
    SharedPreferences.setMockInitialValues({'profile': '{"name":"Hitesh"}', 'consent_at': 'x'});
    await LocalStore.load();
  });

  test('a sign-in that no longer exists clears the phone, and the answer still reaches Supabase', () async {
    final n = AccountGone.cleared.value;
    final r = await ask(400, gone);
    expect(r.body, gone);
    expect(LocalStore.instance.loadProfile(), isNull);
    expect(AccountGone.cleared.value, n + 1);
    // Nothing saved (a new install, or just deleted): nothing to do.
    await ask(400, gone);
    expect(AccountGone.cleared.value, n + 1);
  });

  test('any other failure keeps the details', () async {
    await ask(429, '{"code":429,"error_code":"over_request_rate_limit"}');
    await ask(400, '{"code":400,"error_code":"refresh_token_already_used"}');
    await ask(503, gone);
    await ask(403, '<html>blocked</html>');
    await ask(400, gone, path: '/functions/v1/refresh');
    expect(LocalStore.instance.loadProfile(), isNotNull);
  });
}
