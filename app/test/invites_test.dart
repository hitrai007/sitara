import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/services/invites.dart';

void main() {
  group('share link', () {
    test('carries the code and the first name only', () {
      expect(InviteService.shareLink('abcd2345efgh', 'Asha Rao'), 'https://sitara.today/i/abcd2345efgh?f=Asha');
    });
    test('encodes the name and drops f when there is no name', () {
      expect(InviteService.shareLink('abcd2345efgh', 'José'), 'https://sitara.today/i/abcd2345efgh?f=Jos%C3%A9');
      expect(InviteService.shareLink('abcd2345efgh', '  '), 'https://sitara.today/i/abcd2345efgh');
    });
    test('caps the name at 40 characters', () {
      final f = Uri.parse(InviteService.shareLink('abcd2345efgh', 'x' * 60)).queryParameters['f']!;
      expect(f.length, 40);
    });
  });

  group('links that open the app', () {
    test('a share link round-trips through parse', () {
      final raw = InviteService.fromLink(Uri.parse(InviteService.shareLink('abcd2345efgh', 'José Luis')));
      final inv = InviteService.parse(raw!);
      expect(inv?.code, 'abcd2345efgh');
      expect(inv?.from, 'José');
    });
    test('without a name the friend is "A friend"', () {
      final raw = InviteService.fromLink(Uri.parse('https://sitara.today/i/abcd2345efgh'));
      expect(InviteService.parse(raw!)?.from, 'A friend');
    });
    test('www and a trailing slash are fine', () {
      expect(InviteService.fromLink(Uri.parse('https://www.sitara.today/i/abcd2345efgh/?f=Test')),
          'invite=abcd2345efgh&from=Test');
    });
    test('other links are ignored', () {
      for (final u in [
        'https://sitara.today/',
        'https://sitara.today/read/moon',
        'https://sitara.today/i/ABC',
        'https://sitara.today/i/abcd2345efgh/extra',
        'https://example.com/i/abcd2345efgh',
        'http://sitara.today/i/abcd2345efgh',
      ]) {
        expect(InviteService.fromLink(Uri.parse(u)), isNull, reason: u);
      }
    });
  });

  group('claim answers', () {
    test('a match becomes a pending invite', () {
      final raw = InviteService.fromClaim({'code': 'abcd2345efgh', 'from': 'Riya'});
      expect(InviteService.parse(raw!), (code: 'abcd2345efgh', from: 'Riya'));
    });
    test('no match, a bad code or junk gives nothing', () {
      expect(InviteService.fromClaim(<String, dynamic>{}), isNull);
      expect(InviteService.fromClaim({'code': 'NOPE'}), isNull);
      expect(InviteService.fromClaim({'code': 12}), isNull);
      expect(InviteService.fromClaim('oops'), isNull);
      expect(InviteService.fromClaim(null), isNull);
    });
    test('a match without a name still works', () {
      expect(InviteService.parse(InviteService.fromClaim({'code': 'abcd2345efgh'})!)?.from, 'A friend');
    });
  });

  test('the Play install referrer still parses as before', () {
    expect(InviteService.parse('invite=abcd2345efgh&from=Riya'), (code: 'abcd2345efgh', from: 'Riya'));
  });
}
