import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prayertimes/data/sync/drive_store.dart';

void main() {
  late List<http.Request> seen;
  DriveAppDataStore store(http.Response Function(http.Request) reply) {
    seen = [];
    return DriveAppDataStore(() async => 'token-1', client: MockClient((r) async {
      seen.add(r);
      return reply(r);
    }));
  }

  test('list reads the app folder, page by page, with the token', () async {
    final s = store((r) => r.url.queryParameters['pageToken'] == null
        ? http.Response(jsonEncode({'nextPageToken': 'p2', 'files': [{'id': 'a', 'name': 'sync-phone-1.sqlite', 'modifiedTime': '2026-10-09T10:00:00Z'}]}), 200)
        : http.Response(jsonEncode({'files': [{'id': 'b', 'name': 'history-2026-10-09.sqlite'}]}), 200));
    final files = await s.list();
    expect(files.map((f) => f.name), ['sync-phone-1.sqlite', 'history-2026-10-09.sqlite']);
    expect(seen.first.url.queryParameters['spaces'], 'appDataFolder');
    expect(seen.first.headers['Authorization'], 'Bearer token-1');
    expect(seen.length, 2);
  });

  test('a new file is a multipart upload into appDataFolder; an existing one is replaced', () async {
    final s = store((r) => http.Response('{}', 200));
    await s.upload('sync-phone-1.sqlite', Uint8List.fromList([1, 2, 3]));
    await s.upload('sync-phone-1.sqlite', Uint8List.fromList([4]), id: 'abc');
    expect(seen[0].method, 'POST');
    expect(seen[0].url.queryParameters['uploadType'], 'multipart');
    final body = latin1.decode(seen[0].bodyBytes);
    expect(body, contains('"parents":["appDataFolder"]'));
    expect(body, contains('"name":"sync-phone-1.sqlite"'));
    expect(seen[1].method, 'PATCH');
    expect(seen[1].url.path, endsWith('/files/abc'));
    expect(seen[1].bodyBytes, [4]);
  });

  test('401 asks for a new token; other errors carry the status; a missing file deletes fine', () async {
    expect(() => store((r) => http.Response('', 401)).list(), throwsA(isA<DriveAuthException>()));
    expect(() => store((r) => http.Response('quota', 403)).download('x'), throwsA(isA<DriveException>()));
    await store((r) => http.Response('', 404)).delete('gone');
  });
}
