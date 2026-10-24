import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../app/providers.dart';
import '../../core/engine/day_times.dart';
import '../../core/engine/prayer.dart';
import '../../core/places/cities.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';
import '../../ui/widgets/settings_rows.dart';
import '../alerts/alert_controller.dart';
import '../shell/simple_screens.dart';

final cityIndexProvider = FutureProvider<CityIndex>(
  (ref) async => CityIndex.parse(await rootBundle.loadString('assets/cities.json')),
);

String _offset(Place p) {
  final now = tz.TZDateTime.now(p.location);
  final m = now.timeZoneOffset.inMinutes;
  final sign = m < 0 ? '−' : '+';
  final h = m.abs() ~/ 60;
  final mm = m.abs() % 60;
  return 'GMT$sign$h${mm == 0 ? '' : ':${mm.toString().padLeft(2, '0')}'}';
}

String _coords(Place p) =>
    '${p.latitude.abs().toStringAsFixed(2)}° ${p.latitude >= 0 ? 'N' : 'S'}, '
    '${p.longitude.abs().toStringAsFixed(2)}° ${p.longitude >= 0 ? 'E' : 'W'}';

bool _same(Place a, Place b) => (a.latitude - b.latitude).abs() < 0.01 && (a.longitude - b.longitude).abs() < 0.01;

/// Makes [next] the current place and keeps the old one under Saved.
Future<void> switchPlace(WidgetRef ref, Place next) async {
  final s = ref.read(currentSettingsProvider);
  final repo = ref.read(settingsRepositoryProvider);
  final saved = [
    if (!_same(s.place, next)) s.place,
    ...s.savedPlaces.where((p) => !_same(p, next) && !_same(p, s.place)),
  ];
  await repo.set('places', saved.take(10).toList());
  await repo.set('place', next);
}

/// Names a fix from the device: the geocoder's city, else the nearest
/// bundled city within 30 km, else "My location".
Place placeFromFix(Map<String, Object?> fix, CityIndex index, L l) {
  final lat = (fix['lat'] as num).toDouble();
  final lon = (fix['lon'] as num).toDouble();
  final near = index.nearest(lat, lon);
  final city = near != null && near.$2 < 30 ? near.$1 : null;
  final name = fix['name'] as String? ?? city?.name ?? l.myLocation;
  return Place(
    name: name,
    nameUr: city != null && city.name == name ? city.nameUr : name,
    latitude: lat,
    longitude: lon,
    timeZone: fix['zone'] as String? ?? city?.zone ?? 'Asia/Karachi',
  );
}

/// Asks Android for one fix. Returns null and shows why when it fails.
Future<Place?> locateHere(BuildContext context, WidgetRef ref) async {
  final l = L.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final fix = await ref.read(nativeApiProvider).currentLocation();
  final index = await ref.read(cityIndexProvider.future);
  if (fix == null || fix['error'] != null) {
    messenger?.showSnackBar(SnackBar(
      content: Text(fix?['error'] == 'permission' ? l.locationDenied : l.locationUnavailable),
    ));
    return null;
  }
  return placeFromFix(fix, index, l);
}

/// Locations board: the current place with today's times, Saved, and Add.
class LocationsScreen extends ConsumerWidget {
  const LocationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final c = context.c;
    final s = ref.watch(currentSettingsProvider);
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';
    final today = ref.watch(dayTimesProvider(ref.watch(todayDateProvider)));
    final repo = ref.read(settingsRepositoryProvider);
    String name(Place p) => urduUi ? p.nameUr : p.name;

    String fiveTimes(Place p) {
      final d = const PrayerEngine().compute(p, CivilDate.of(tz.TZDateTime.from(ref.read(clockProvider).now(), p.location)), s.rules);
      return [
        for (final pr in [Prayer.fajr, Prayer.asr, Prayer.maghrib, Prayer.isha])
          '${PrayerNames.en(pr.key, friday: false)} ${fmtTimeShort(d.window(pr).start)}',
      ].join(' · ');
    }

    return PageScaffold(title: l.locations, back: true, children: [
      SettingsGroup(title: l.currentPlace, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
            Text(name(s.place), style: context.type.title.copyWith(color: c.ink)),
            Text(ltr(l.coordsZone(_coords(s.place).split(', ').first, _coords(s.place).split(', ').last, _offset(s.place))),
                style: context.type.secondary.copyWith(color: c.ink2)),
            const SizedBox(height: 8),
            Row(children: [
              for (final p in Prayer.values)
                Expanded(
                  child: Column(children: [
                    Text(PrayerNames.en(p.key, friday: false), style: context.type.caption.copyWith(color: c.ink2)),
                    Text(fmtTimeShort(today.window(p).start), style: context.type.time.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          ]),
        ),
        SwitchRow(
          label: l.updateAutomatically,
          note: l.updateAutomaticallyNote,
          value: s.autoLocation,
          onChanged: (v) => repo.set('autoLocation', v),
        ),
      ]),
      if (s.savedPlaces.isNotEmpty)
        SettingsGroup(title: l.saved, children: [
          for (final p in s.savedPlaces)
            Pressable(
              onTap: () => switchPlace(ref, p),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
                child: Row(spacing: 8, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name(p), style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                      Text('${_offset(p)} · ${distanceKm(s.place.latitude, s.place.longitude, p.latitude, p.longitude).round()} km',
                          style: context.type.secondary.copyWith(color: c.ink2)),
                      Text(fiveTimes(p), style: context.type.secondary.copyWith(color: c.ink2)),
                    ]),
                  ),
                  Pressable(
                    semanticLabel: l.removePlace(name(p)),
                    onTap: () => repo.set('places', s.savedPlaces.where((x) => !_same(x, p)).toList()),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(child: Text('×', style: context.type.title.copyWith(color: c.ink2))),
                    ),
                  ),
                ]),
              ),
            ),
        ]),
      SettingsGroup(title: l.addPlace, children: [
        LinkRow(label: l.searchCity, onTap: () => context.push('/more/locations/search')),
      ]),
    ]);
  }
}

/// Search a city (LocationSearch board), with current location and coordinates.
class LocationSearchScreen extends ConsumerStatefulWidget {
  const LocationSearchScreen({super.key, this.onPicked});

  /// Onboarding passes its own step; otherwise the screen pops.
  final ValueChanged<Place>? onPicked;

  @override
  ConsumerState<LocationSearchScreen> createState() => _LocationSearchState();
}

class _LocationSearchState extends ConsumerState<LocationSearchScreen> {
  final _query = TextEditingController();
  bool _locating = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _pick(Place p) async {
    await switchPlace(ref, p);
    if (!mounted) return;
    if (widget.onPicked != null) {
      widget.onPicked!(p);
    } else {
      context.pop();
    }
  }

  Future<void> _here() async {
    setState(() => _locating = true);
    final p = await locateHere(context, ref);
    if (!mounted) return;
    setState(() => _locating = false);
    if (p != null) await _pick(p);
  }

  Future<void> _coords() async {
    final l = L.of(context);
    final lat = TextEditingController();
    final lon = TextEditingController();
    final name = TextEditingController();
    final zone = await ref.read(nativeApiProvider).timeZone() ?? ref.read(currentSettingsProvider).place.timeZone;
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(l.enterCoordinates),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: l.placeName)),
          TextField(
            controller: lat,
            decoration: InputDecoration(labelText: '${l.latitude} (24.86)'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          ),
          TextField(
            controller: lon,
            decoration: InputDecoration(labelText: '${l.longitude} (67.00)'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(d, true), child: Text(l.useThese)),
        ],
      ),
    );
    final la = double.tryParse(lat.text.trim());
    final lo = double.tryParse(lon.text.trim());
    if (ok != true || la == null || lo == null || la.abs() > 90 || lo.abs() > 180) return;
    final index = await ref.read(cityIndexProvider.future);
    final near = index.nearest(la, lo);
    final label = name.text.trim().isNotEmpty ? name.text.trim() : (near != null && near.$2 < 30 ? near.$1.name : l.myLocation);
    await _pick(Place(name: label, nameUr: label, latitude: la, longitude: lo, timeZone: zone));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;
    final index = ref.watch(cityIndexProvider).value;
    final results = index?.search(_query.text) ?? const <City>[];
    final urduUi = Localizations.localeOf(context).languageCode == 'ur';

    return PageScaffold(title: l.searchCity, back: widget.onPicked == null, children: [
      Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
        child: TextField(
          controller: _query,
          autofocus: widget.onPicked == null,
          style: context.type.body.copyWith(color: c.ink),
          cursorColor: c.ink,
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: l.searchHint,
            hintStyle: context.type.body.copyWith(color: c.ink2),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      SettingsGroup(title: l.addPlace, children: [
        LinkRow(label: _locating ? l.locating : l.useCurrentLocation, onTap: _locating ? () {} : _here),
        LinkRow(label: l.enterCoordinates, onTap: _coords),
      ]),
      if (index != null)
        results.isEmpty
            ? Note(l.noCities)
            : SettingsGroup(title: l.cities, children: [
                for (final city in results)
                  Pressable(
                    onTap: () => _pick(city.place),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(urduUi ? city.nameUr : city.name,
                                style: context.type.body.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
                            Text(city.region, style: context.type.secondary.copyWith(color: c.ink2)),
                          ]),
                        ),
                        if (!urduUi && city.nameUr != city.name)
                          Text(city.nameUr,
                              locale: const Locale('ur'),
                              style: AppText.urduList.copyWith(fontSize: 15, color: c.ink2, height: 1.8)),
                      ]),
                    ),
                  ),
              ]),
    ]);
  }
}

/// With "Update automatically" on, moves the times to where the phone is
/// whenever the app opens, if that is more than 25 km from the current place.
Future<void> autoUpdateLocation(WidgetRef ref, L l) async {
  final s = ref.read(currentSettingsProvider);
  if (!s.autoLocation) return;
  final fix = await ref.read(nativeApiProvider).currentLocation();
  if (fix == null || fix['error'] != null) return;
  final index = await ref.read(cityIndexProvider.future);
  final next = placeFromFix(fix, index, l);
  if (distanceKm(s.place.latitude, s.place.longitude, next.latitude, next.longitude) < 25) return;
  await switchPlace(ref, next);
}
