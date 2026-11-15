import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/engine/day_times.dart';
import '../core/engine/hijri_online.dart';

/// What one online check found: which source answered and the month starts it gave that passed the
/// checks. [from] is null when neither source could be read or believed; the date then stays "expected".
class HijriOnlineResult {
  const HijriOnlineResult(this.from, this.starts);

  final HijriOnlineSource? from;
  final Map<(int, int), CivilDate> starts;
}

/// Confirms Pakistan's Hijri month start online (docs/research/hijri-pakistan.md): Daily Jang's website
/// header first, then the pakistan-hijri list. Nothing personal is sent: two plain GETs of public pages.
class HijriOnlineService {
  HijriOnlineService({http.Client? client}) : _http = client ?? http.Client();

  static final jangUrl = Uri.https('jang.com.pk', '/');
  static final hijriApiUrl = Uri.https('pakistan-hijri.github.io', '/hijri-api/hijri/overrides.json');

  static const _timeout = Duration(seconds: 20);
  static const _maxBytes = 3 * 1024 * 1024;

  final http.Client _http;

  /// Asks Jang, then the backup list. [known] holds the month starts the app already trusts (the bundled
  /// table and earlier online starts); [today] is today's date in Pakistan.
  Future<HijriOnlineResult> check({required Map<(int, int), CivilDate> known, required CivilDate today}) async {
    final jang = await _get(jangUrl);
    if (jang != null) {
      final reading = JangHeader.parse(jang);
      // The header is typed each morning; one more than three days old (or from tomorrow) isn't believed.
      if (reading != null && reading.date.daysUntil(today) <= 3 && today.daysUntil(reading.date) <= 0) {
        final candidates = reading.starts;
        final ok = OnlineStartCheck.accept(candidates, known: known, today: today);
        if (ok.length == candidates.length) return HijriOnlineResult(HijriOnlineSource.jang, ok);
      }
    }
    final api = await _get(hijriApiUrl);
    if (api != null) {
      // Only the last few months matter; older entries are in the bundled table or long past.
      final recent = {
        for (final e in HijriApiFeed.parse(api).entries)
          if (e.value.daysUntil(today) <= 120) e.key: e.value,
      };
      final ok = OnlineStartCheck.accept(recent, known: known, today: today);
      if (ok.isNotEmpty) return HijriOnlineResult(HijriOnlineSource.hijriApi, ok);
    }
    return const HijriOnlineResult(null, {});
  }

  Future<String?> _get(Uri url) async {
    try {
      final r = await _http
          .get(url, headers: const {'User-Agent': 'Mozilla/5.0 (Linux; Android) PrayerTimes'})
          .timeout(_timeout);
      if (r.statusCode != 200 || r.bodyBytes.length > _maxBytes) return null;
      return utf8.decode(r.bodyBytes, allowMalformed: true);
    } on Exception {
      return null;
    }
  }
}
