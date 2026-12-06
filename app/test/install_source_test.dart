import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/services/install_source.dart';

void main() {
  group('InstallSource.fromReferrer (Android, Play install referrer)', () {
    test('a friend invite says invite, never the code or the name', () {
      expect(InstallSource.fromReferrer('invite=abcd2345efgh&from=Riya'), {'via': 'invite', 'source': 'invite'});
    });
    test('our own /get link', () {
      expect(InstallSource.fromReferrer('utm_source=instagram&utm_medium=web&utm_content=bio'),
          {'via': 'link', 'source': 'instagram', 'medium': 'web', 'content': 'bio'});
    });
    test('an ad with a campaign', () {
      expect(InstallSource.fromReferrer('utm_source=Instagram&utm_medium=paid_social&utm_campaign=dec-launch'),
          {'via': 'campaign', 'source': 'instagram', 'medium': 'paid_social', 'campaign': 'dec-launch'});
    });
    test('Google Ads: the click id only as a yes, never its value', () {
      expect(InstallSource.fromReferrer('gclid=Cj0KCQabc123'), {'via': 'campaign', 'source': 'google', 'gclid': true});
    });
    test('Meta encrypted content is dropped, not cut', () {
      final r = InstallSource.fromReferrer(
          'utm_source=apps.facebook.com&utm_campaign=fb4a&utm_content=%7B%22app%22%3A0%2C%22t%22%3A1%7D');
      expect(r, {'via': 'campaign', 'source': 'apps.facebook.com', 'campaign': 'fb4a'});
    });
    test('found in the Play Store', () {
      expect(InstallSource.fromReferrer('utm_source=google-play&utm_medium=organic'),
          {'via': 'store', 'source': 'google-play', 'medium': 'organic'});
    });
    test('no referrer (side-loaded) or junk', () {
      expect(InstallSource.fromReferrer(null), {'via': 'unknown'});
      expect(InstallSource.fromReferrer(''), {'via': 'unknown'});
      expect(InstallSource.fromReferrer('hello world'), {'via': 'unknown'});
    });
  });

  group('InstallSource.fromClaim (iPhone, sitara.today claim)', () {
    test('invite tap', () {
      expect(InstallSource.fromClaim({'code': 'abcd2345efgh', 'from': 'Riya'}), {'via': 'invite', 'source': 'invite'});
    });
    test('/get tap', () {
      expect(InstallSource.fromClaim({'src': {'source': 'instagram', 'medium': 'paid_social', 'content': null}}),
          {'via': 'link', 'source': 'instagram', 'medium': 'paid_social'});
    });
    test('nothing matched, or a bad answer', () {
      expect(InstallSource.fromClaim(<String, dynamic>{}), {'via': 'unknown'});
      expect(InstallSource.fromClaim(null), {'via': 'unknown'});
      expect(InstallSource.fromClaim({'src': {'source': 'Riya Sharma'}}), {'via': 'unknown'});
    });
  });
}
