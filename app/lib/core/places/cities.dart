import 'dart:convert';
import 'dart:math' as math;

import '../engine/day_times.dart';

/// A city from the bundled list (assets/cities.json).
class City {
  const City({required this.name, required this.nameUr, required this.region, required this.lat, required this.lon, required this.zone});

  final String name;
  final String nameUr;

  /// Province or state, and country.
  final String region;
  final double lat;
  final double lon;
  final String zone;

  Place get place => Place(name: name, nameUr: nameUr, latitude: lat, longitude: lon, timeZone: zone);

  factory City.fromJson(Map<String, Object?> j) => City(
        name: j['name'] as String,
        nameUr: j['nameUr'] as String? ?? j['name'] as String,
        region: j['region'] as String? ?? '',
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        zone: j['zone'] as String,
      );
}

/// Offline city search and nearest-city lookup.
class CityIndex {
  CityIndex(this.cities);

  factory CityIndex.parse(String json) =>
      CityIndex([for (final e in jsonDecode(json) as List) City.fromJson((e as Map).cast<String, Object?>())]);

  final List<City> cities;

  static String _fold(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[āáàâäãå]'), 'a')
      .replaceAll('ç', 'c')
      .replaceAll('ñ', 'n')
      .replaceAll(RegExp('[ūúùûü]'), 'u')
      .replaceAll(RegExp('[īíìîï]'), 'i')
      .replaceAll(RegExp('[ōóòôöõ]'), 'o')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp(r"[^a-z0-9؀-ۿ ]"), '');

  /// Cities whose name starts with [query] first, then those that contain it
  /// in the name or region. Urdu names match too.
  List<City> search(String query, {int limit = 30}) {
    final q = _fold(query.trim());
    if (q.isEmpty) return cities.take(limit).toList();
    final starts = <City>[];
    final contains = <City>[];
    for (final c in cities) {
      final n = _fold(c.name);
      if (n.startsWith(q) || c.nameUr.startsWith(query.trim())) {
        starts.add(c);
      } else if (n.contains(q) || _fold(c.region).contains(q) || c.nameUr.contains(query.trim())) {
        contains.add(c);
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }

  /// The nearest city and its distance in km.
  (City, double)? nearest(double lat, double lon) {
    (City, double)? best;
    for (final c in cities) {
      final d = distanceKm(lat, lon, c.lat, c.lon);
      if (best == null || d < best.$2) best = (c, d);
    }
    return best;
  }
}

/// Great-circle distance in km.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return 2 * r * math.asin(math.sqrt(a));
}
