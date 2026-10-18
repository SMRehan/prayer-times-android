import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/places/cities.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  final index = CityIndex.parse(File('assets/cities.json').readAsStringSync());

  test('every bundled zone exists in the time zone database', () {
    tzdata.initializeTimeZones();
    for (final c in index.cities) {
      expect(() => tz.getLocation(c.zone), returnsNormally, reason: c.name);
    }
  });

  test('prefix matches come first: "lah" finds Lahore', () {
    expect(index.search('lah').first.name, 'Lahore');
  });

  test('accents and Urdu: "sao" finds São Paulo, "کراچی" finds Karachi', () {
    expect(index.search('sao').first.name, 'São Paulo');
    expect(index.search('کراچی').first.name, 'Karachi');
  });

  test('region search: "punjab" lists Punjab cities', () {
    expect(index.search('punjab').map((c) => c.region), everyElement(contains('Punjab')));
  });

  test('nearest city to a point in Clifton, Karachi is Karachi', () {
    final (c, d) = index.nearest(24.81, 67.03)!;
    expect(c.name, 'Karachi');
    expect(d, lessThan(10));
  });
}
