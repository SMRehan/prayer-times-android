import '../engine/day_times.dart';
import '../places/cities.dart';

/// Moves the times only when the phone is this far from the current place.
const moveAfterKm = 25.0;

bool samePlace(Place a, Place b) => (a.latitude - b.latitude).abs() < 0.01 && (a.longitude - b.longitude).abs() < 0.01;

/// The saved places after switching to [next]: the old place first, then the rest, at most 10.
List<Place> placesAfterSwitch(Place current, List<Place> saved, Place next) => [
      if (!samePlace(current, next)) current,
      ...saved.where((p) => !samePlace(p, next) && !samePlace(p, current)),
    ].take(10).toList();

/// Names a fix from the device: the geocoder's city, else the nearest bundled city within 30 km,
/// else [fallbackName] ("My location").
Place placeFromFix(Map<String, Object?> fix, CityIndex index, String fallbackName) {
  final lat = (fix['lat'] as num).toDouble();
  final lon = (fix['lon'] as num).toDouble();
  final near = index.nearest(lat, lon);
  final city = near != null && near.$2 < 30 ? near.$1 : null;
  final name = fix['name'] as String? ?? city?.name ?? fallbackName;
  return Place(
    name: name,
    nameUr: city != null && city.name == name ? city.nameUr : name,
    latitude: lat,
    longitude: lon,
    timeZone: fix['zone'] as String? ?? city?.zone ?? 'Asia/Karachi',
  );
}

/// Where the phone is now, if it has moved [moveAfterKm] or more from [current]; else null.
Place? movedTo(Map<String, Object?>? fix, Place current, CityIndex index, String fallbackName) {
  if (fix == null || fix['error'] != null) return null;
  final next = placeFromFix(fix, index, fallbackName);
  return distanceKm(current.latitude, current.longitude, next.latitude, next.longitude) < moveAfterKm ? null : next;
}
