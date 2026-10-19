import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'sync_engine.dart';

/// Thrown when Drive says the token is no longer good (401), so the caller
/// can get a fresh one and try once more.
class DriveAuthException implements Exception {
  const DriveAuthException();
}

class DriveException implements Exception {
  const DriveException(this.status, this.body);

  final int status;
  final String body;

  @override
  String toString() => 'Drive $status: $body';
}

/// The Drive app data folder: hidden from the user's files, visible only to
/// this app, reached with the non-sensitive `drive.appdata` scope.
class DriveAppDataStore implements SyncStore {
  DriveAppDataStore(this.accessToken, {http.Client? client}) : _http = client ?? http.Client();

  static const scope = 'https://www.googleapis.com/auth/drive.appdata';
  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3';

  final Future<String> Function() accessToken;
  final http.Client _http;

  Future<Map<String, String>> _headers([Map<String, String> extra = const {}]) async =>
      {'Authorization': 'Bearer ${await accessToken()}', ...extra};

  http.Response _check(http.Response r) {
    if (r.statusCode == 401) throw const DriveAuthException();
    if (r.statusCode >= 300) throw DriveException(r.statusCode, r.body);
    return r;
  }

  @override
  Future<List<RemoteFile>> list() async {
    final out = <RemoteFile>[];
    String? page;
    do {
      final uri = Uri.parse('$_api/files').replace(queryParameters: {
        'spaces': 'appDataFolder',
        'fields': 'nextPageToken,files(id,name,modifiedTime)',
        'pageSize': '1000',
        'pageToken': ?page,
      });
      final body = jsonDecode(_check(await _http.get(uri, headers: await _headers())).body) as Map;
      for (final f in (body['files'] as List? ?? const [])) {
        out.add(RemoteFile(
          id: f['id'] as String,
          name: f['name'] as String,
          modified: DateTime.tryParse(f['modifiedTime'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
        ));
      }
      page = body['nextPageToken'] as String?;
    } while (page != null);
    return out;
  }

  @override
  Future<Uint8List> download(String id) async {
    final r = _check(await _http.get(Uri.parse('$_api/files/$id?alt=media'), headers: await _headers()));
    return r.bodyBytes;
  }

  @override
  Future<void> upload(String name, Uint8List bytes, {String? id}) async {
    if (id != null) {
      _check(await _http.patch(
        Uri.parse('$_upload/files/$id?uploadType=media'),
        headers: await _headers({'Content-Type': 'application/x-sqlite3'}),
        body: bytes,
      ));
      return;
    }
    // Multipart: metadata (name, parent folder) and the file in one request.
    const boundary = 'prayertimes-sync-boundary';
    final meta = jsonEncode({'name': name, 'parents': ['appDataFolder']});
    final body = BytesBuilder()
      ..add(utf8.encode('--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'))
      ..add(utf8.encode('--$boundary\r\nContent-Type: application/x-sqlite3\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    _check(await _http.post(
      Uri.parse('$_upload/files?uploadType=multipart'),
      headers: await _headers({'Content-Type': 'multipart/related; boundary=$boundary'}),
      body: body.takeBytes(),
    ));
  }

  @override
  Future<void> delete(String id) async {
    final r = await _http.delete(Uri.parse('$_api/files/$id'), headers: await _headers());
    if (r.statusCode == 404) return;
    _check(r);
  }
}
