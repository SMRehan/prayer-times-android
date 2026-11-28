import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prayertimes/core/app_update.dart';
import 'package:prayertimes/data/app_update_service.dart';

/// GitHub's `releases/latest` answer, trimmed to what the app reads.
Map<String, Object?> release({String tag = 'v1.1.0', bool draft = false, bool pre = false, List<String>? assets}) => {
      'tag_name': tag,
      'html_url': 'https://github.com/SMRehan/prayer-times-android/releases/tag/$tag',
      'draft': draft,
      'prerelease': pre,
      'assets': [
        for (final a in assets ?? ['prayer-times-phone-12.apk', 'prayer-times-watch-12.apk'])
          {'name': a, 'browser_download_url': 'https://github.com/SMRehan/prayer-times-android/releases/download/$tag/$a'},
      ],
    };

void main() {
  group('AppRelease.parse', () {
    test('reads the version, the phone build number and both APKs', () {
      final r = AppRelease.parse(release())!;
      expect(r.name, '1.1.0');
      expect(r.code, 12);
      expect(r.phoneUrl, endsWith('/prayer-times-phone-12.apk'));
      expect(r.watchUrl, endsWith('/prayer-times-watch-12.apk'));
      expect(r.pageUrl, endsWith('/tag/v1.1.0'));
    });

    test('skips drafts, pre-releases and releases without a phone APK', () {
      expect(AppRelease.parse(release(draft: true)), isNull);
      expect(AppRelease.parse(release(pre: true)), isNull);
      expect(AppRelease.parse(release(assets: ['prayer-times-watch-12.apk', 'notes.txt'])), isNull);
      expect(AppRelease.parse('not json'), isNull);
    });

    test('a watch APK is optional', () {
      final r = AppRelease.parse(release(assets: ['prayer-times-phone-7.apk']))!;
      expect(r.code, 7);
      expect(r.watchUrl, isNull);
    });

    test('newer only when its build number is higher than the installed one', () {
      final r = AppRelease.parse(release())!;
      expect(r.newerThan(11), isTrue);
      expect(r.newerThan(12), isFalse);
      expect(r.newerThan(40), isFalse);
      // A local dev build is code 1: always behind a release.
      expect(r.newerThan(1), isTrue);
    });

    test('survives a round trip through settings', () {
      final r = AppRelease.fromJson(jsonDecode(jsonEncode(AppRelease.parse(release())!.toJson())))!;
      expect((r.name, r.code, r.phoneUrl != null, r.watchUrl != null), ('1.1.0', 12, true, true));
      expect(AppRelease.fromJson(const <String, Object?>{}), isNull);
    });
  });

  group('AppUpdateService', () {
    test('asks the public latest-release page and parses it', () async {
      late http.Request sent;
      final s = AppUpdateService(client: MockClient((req) async {
        sent = req;
        return http.Response(jsonEncode(release()), 200);
      }));
      final r = await s.check();
      expect(r.failed, isFalse);
      expect(r.release?.name, '1.1.0');
      expect(sent.url.toString(), 'https://api.github.com/repos/SMRehan/prayer-times-android/releases/latest');
      // Nothing identifying is sent: no auth, a generic user agent.
      expect(sent.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
      expect(sent.headers['User-Agent'], 'PrayerTimes');
    });

    test('no release yet is not a failure', () async {
      final r = await AppUpdateService(client: MockClient((_) async => http.Response('{}', 404))).check();
      expect((r.release, r.failed), (null, false));
    });

    test('errors and odd answers are failures', () async {
      expect((await AppUpdateService(client: MockClient((_) async => http.Response('', 500))).check()).failed, isTrue);
      expect((await AppUpdateService(client: MockClient((_) async => throw Exception('offline'))).check()).failed, isTrue);
    });
  });

  group('UpdateOffer', () {
    final r = AppRelease.parse(release())!; // build 12, with a watch APK

    test('nothing to offer when phone and watch are current', () {
      expect(UpdateOffer.of(r, phoneCode: 12, watchCode: 12), isNull);
    });

    test('phone behind, watch current: phone only', () {
      final o = UpdateOffer.of(r, phoneCode: 9, watchCode: 12)!;
      expect((o.phone, o.watch), (true, false));
    });

    test('phone current, watch behind: watch only', () {
      final o = UpdateOffer.of(r, phoneCode: 12, watchCode: 5)!;
      expect((o.phone, o.watch), (false, true));
    });

    test('a watch that never reported its version is not counted as behind', () {
      expect(UpdateOffer.of(r, phoneCode: 12), isNull);
      expect(UpdateOffer.of(r, phoneCode: 9)!.watch, isFalse);
    });

    test('a release without a watch APK never offers the watch', () {
      final phoneOnly = AppRelease.parse(release(assets: ['prayer-times-phone-12.apk']))!;
      expect(UpdateOffer.of(phoneOnly, phoneCode: 12, watchCode: 1), isNull);
    });

    test('unknown phone version: nothing yet', () {
      expect(UpdateOffer.of(r, phoneCode: null, watchCode: 1), isNull);
    });
  });
}
