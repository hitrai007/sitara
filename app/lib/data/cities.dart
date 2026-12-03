import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// City search over GeoNames (cities with 15,000+ people, CC BY 4.0), built by
/// `tools/make_cities.py` into `assets/content/cities.tsv`. Biggest cities come first.
class City {
  const City(this.name, this.ascii, this.region, this.country, this.place);
  final String name;
  final String ascii; // lower-case, accents stripped, for matching
  final String region;
  final String country;
  final Place place;
}

/// Old names people still type.
const _aliases = {
  'bangalore': 'bengaluru',
  'bombay': 'mumbai',
  'calcutta': 'kolkata',
  'madras': 'chennai',
  'gurgaon': 'gurugram',
  'poona': 'pune',
  'baroda': 'vadodara',
  'trivandrum': 'thiruvananthapuram',
  'mysore': 'mysuru',
  'peking': 'beijing',
};

List<City>? _cache;

Future<List<City>> loadCities() async {
  if (_cache != null) return _cache!;
  final text = await rootBundle.loadString('assets/content/cities.tsv');
  final lines = text.split('\n');
  final zones = lines.first.split('\t');
  final out = <City>[];
  for (final l in lines.skip(1)) {
    if (l.isEmpty) continue;
    final c = l.split('\t');
    final name = c[0], region = c[2], country = c[3];
    // Region only when it adds something ("Pune, Maharashtra, India"; "Singapore" stays short).
    final label = [name, if (region.isNotEmpty && region != name) region, if (country != name) country].join(', ');
    out.add(City(
      name,
      (c[1].isEmpty ? name : c[1]).toLowerCase(),
      region,
      country,
      Place(name: label, lat: double.parse(c[4]), lon: double.parse(c[5]), tz: zones[int.parse(c[6])]),
    ));
  }
  return _cache = out;
}

/// Name starts with the query first, then any word in the name, then region or country. Within
/// each group the [prefer]red country (where you were born, India by default) comes first, then
/// bigger cities, so "pu" offers Pune before Pudong.
List<Place> searchCities(List<City> all, String query, {int limit = 12, String? prefer}) {
  var q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  q = _aliases[q] ?? q;
  final home = prefer ?? 'India';
  final groups = List.generate(6, (_) => <Place>[]); // [home, elsewhere] x [starts, word, rest]
  for (final c in all) {
    final n = c.name.toLowerCase();
    final int g;
    if (n.startsWith(q) || c.ascii.startsWith(q)) {
      g = 0;
    } else if (n.contains(' $q') || c.ascii.contains(' $q') || n.contains('-$q')) {
      g = 2;
    } else if (q.length > 3 && c.place.name.toLowerCase().contains(q)) {
      g = 4;
    } else {
      continue;
    }
    final bucket = groups[g + (c.country == home ? 0 : 1)];
    if (bucket.length < limit) bucket.add(c.place);
  }
  return [for (final b in groups) ...b].take(limit).toList();
}

/// The country at the end of a place label ("Pune, Maharashtra, India" gives "India").
String? countryOf(Place? p) => p?.name.split(', ').last;

/// Credit required by the GeoNames licence. Shown in Settings, Licences.
const citiesCredit = 'City data from GeoNames (geonames.org), CC BY 4.0.';
