import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/db/app_db.dart';
import '../../data/marks_repository.dart';
import '../../data/settings_repository.dart';
import '../../data/sync/drive_store.dart';
import '../../data/sync/sync_engine.dart';
import '../../platform/native_api.dart';

/// The Web OAuth client id of the Google Cloud project, given at build
/// time: `--dart-define=GOOGLE_SERVER_CLIENT_ID=….apps.googleusercontent.com`.
/// Empty means Drive sync isn't set up in this build.
const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

enum SyncOutcome { done, notConfigured, signedOut, failed }

/// Signs in with Google (scope `drive.appdata` only) and runs [SyncEngine]
/// against the Drive app folder. Used by the app and the background runner.
class SyncService {
  SyncService({required this.db, required this.marks, required this.settings, required this.native});

  final AppDatabase db;
  final MarksRepository marks;
  final SettingsRepository settings;
  final NativeApi native;

  static Future<void>? _init;
  static bool get configured => googleServerClientId.isNotEmpty;

  static Future<void> _ensureInit() =>
      _init ??= GoogleSignIn.instance.initialize(serverClientId: googleServerClientId);

  /// Asks the user to pick an account and allow the app folder. Returns the
  /// email, or null when they back out.
  Future<String?> signIn() async {
    if (!configured) return null;
    await _ensureInit();
    try {
      final account = await GoogleSignIn.instance.authenticate(scopeHint: const [DriveAppDataStore.scope]);
      await account.authorizationClient.authorizeScopes(const [DriveAppDataStore.scope]);
      await settings.set('syncEmail', account.email);
      await settings.set('syncOn', true);
      return account.email;
    } on GoogleSignInException catch (e) {
      debugPrint('sign-in: ${e.code} ${e.description}');
      return null;
    }
  }

  Future<void> signOut() async {
    if (configured) {
      await _ensureInit();
      await GoogleSignIn.instance.disconnect();
    }
    await settings.set('syncOn', false);
  }

  /// A token without asking the user; null if they need to sign in again.
  Future<String?> _silentToken() async {
    await _ensureInit();
    final account = await GoogleSignIn.instance.attemptLightweightAuthentication();
    final authz = await account?.authorizationClient.authorizationForScopes(const [DriveAppDataStore.scope]);
    return authz?.accessToken;
  }

  /// Runs [work] with an engine on the signed-in Drive. A stale token is
  /// dropped and [work] tried once more with a fresh one. Null when the
  /// user has to sign in again.
  Future<T?> _withEngine<T>(Future<T> Function(SyncEngine engine) work) async {
    var token = await _silentToken();
    if (token == null) return null;
    final tmp = await Directory((await getTemporaryDirectory()).path).createTemp('sync');
    final name = _deviceName ??= (await native.deviceName()) ?? 'Phone';
    SyncEngine engine(String t) => SyncEngine(
          db: db,
          store: DriveAppDataStore(() async => t),
          marks: marks,
          settings: settings,
          tmp: tmp,
          deviceName: name,
        );
    try {
      try {
        return await work(engine(token));
      } on DriveAuthException {
        await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(accessToken: token);
        token = await _silentToken();
        if (token == null) return null;
        return await work(engine(token));
      }
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  /// One sync. Never throws: the outcome and any error are saved for the
  /// Backup and sync screen.
  /// Changes from other devices the last [run] applied here (0 when it failed or found none).
  int lastApplied = 0;

  Future<SyncOutcome> run() async {
    lastApplied = 0;
    final s = await settings.read();
    if (!s.syncOn) return SyncOutcome.signedOut;
    if (!configured) return SyncOutcome.notConfigured;
    try {
      final report = await _withEngine((e) => e.sync());
      if (report == null) {
        await settings.set('syncError', 'signedOut');
        return SyncOutcome.signedOut;
      }
      lastApplied = report.applied;
      await settings.set('syncLast', report.at.millisecondsSinceEpoch);
      await settings.set('syncDevices', [for (final d in report.devices) '${d.name}|${d.lastExport.toUtc().toIso8601String()}']);
      await settings.set('syncError', '');
      return SyncOutcome.done;
    } catch (e, st) {
      debugPrint('sync failed: $e\n$st');
      await settings.set('syncError', e.toString());
      return SyncOutcome.failed;
    }
  }

  /// The daily copies in Drive, newest first.
  Future<List<String>> historyDates() async => await _withEngine((e) => e.historyDates()) ?? const [];

  /// Puts that day's copy back, then syncs so other devices follow.
  Future<int> restoreDay(String isoDate) async {
    final n = await _withEngine((e) => e.restoreDay(isoDate)) ?? 0;
    if (n > 0) await run();
    return n;
  }

  static String? _deviceName;

  /// All marks as CSV, through the share sheet.
  Future<void> exportCsv() async {
    final rows = await db.select(db.marks).get();
    await native.shareFile('prayer-record.csv', marksCsv(rows), 'text/csv');
  }
}
