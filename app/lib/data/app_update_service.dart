import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_update.dart';

/// What one check found: the latest release ([release] null when there is none yet), or [failed] when
/// GitHub couldn't be reached or answered oddly.
class AppUpdateResult {
  const AppUpdateResult(this.release, {this.failed = false});

  final AppRelease? release;
  final bool failed;
}

/// Asks GitHub for the app's latest release. One plain GET of a public page: GitHub sees the phone's
/// address and nothing else (no account, no id).
class AppUpdateService {
  AppUpdateService({http.Client? client}) : _http = client ?? http.Client();

  static final latestUrl = Uri.https('api.github.com', '/repos/SMRehan/prayer-times-android/releases/latest');

  static const _timeout = Duration(seconds: 20);

  final http.Client _http;

  Future<AppUpdateResult> check() async {
    try {
      final r = await _http.get(latestUrl, headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'PrayerTimes',
      }).timeout(_timeout);
      // No release published yet.
      if (r.statusCode == 404) return const AppUpdateResult(null);
      if (r.statusCode != 200) return const AppUpdateResult(null, failed: true);
      return AppUpdateResult(AppRelease.parse(jsonDecode(r.body)));
    } catch (_) {
      return const AppUpdateResult(null, failed: true);
    }
  }
}
