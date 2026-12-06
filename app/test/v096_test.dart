import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/core/time_format.dart';
import 'package:sitara/features/home/share_card.dart';

void main() {
  test('carry-over wording follows the tab (readings never change, only the day words)', () {
    const t = 'Today is still a people day, but quieter than yesterday. Family more than friends.';
    expect(dayWords(t, 0), t);
    expect(dayWords(t, 1), 'Tomorrow is still a people day, but quieter than today. Family more than friends.');
  });

  test('the share text carries the invite link and never says "your day" or "now"', () {
    final s = dayCardText('https://sitara.today/i/abc?f=Hitesh&s=d');
    expect(s, 'Sitara shows the best hour in each day. Find yours: https://sitara.today/i/abc?f=Hitesh&s=d');
    expect(s.contains('your day'), isFalse);
    expect(RegExp(r'\bnow\b').hasMatch(s), isFalse);
  });
}
