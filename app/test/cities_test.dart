import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/data/cities.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('GeoNames search finds Pune first, old names and accents', () async {
    final all = await loadCities();
    expect(all.length, greaterThan(30000));
    final pune = searchCities(all, 'pune').first;
    expect(pune.name, 'Pune, Maharashtra, India');
    expect(pune.tz, 'Asia/Kolkata');
    expect(searchCities(all, 'Bangalore').first.name, startsWith('Bengaluru'));
    expect(searchCities(all, 'sao paulo').first.name, startsWith('São Paulo'));
    expect(searchCities(all, 'pu').first.name, 'Pune, Maharashtra, India');
    expect(searchCities(all, 'pu', prefer: 'China').first.name, contains('China'));
  });
}
