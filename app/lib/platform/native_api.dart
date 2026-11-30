import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

/// One line of the Alert log: an event that is planned or that fired, and what happened to it.
class AlertLogRow {
  const AlertLogRow({
    required this.at,
    required this.kind,
    required this.title,
    required this.detail,
    required this.type,
    this.firedAt,
    this.outcome,
    this.replay = false,
  });

  factory AlertLogRow.fromJson(Map<String, dynamic> j) => AlertLogRow(
        at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num?)?.toInt() ?? 0),
        kind: j['kind'] as String? ?? '',
        title: j['title'] as String? ?? '',
        detail: j['detail'] as String? ?? '',
        type: j['type'] as String? ?? '',
        firedAt: j['firedAt'] == null ? null : DateTime.fromMillisecondsSinceEpoch((j['firedAt'] as num).toInt()),
        outcome: j['outcome'] as String?,
        replay: j['replay'] as bool? ?? false,
      );

  /// When it was planned for.
  final DateTime at;
  final String kind;
  final String title;

  /// The sound moment (start, azan, prefBeep, endBeep) or the live phase (approach, started ...).
  final String detail;
  final String type;
  final DateTime? firedAt;
  final String? outcome;
  final bool replay;
}

class AlertLogData {
  const AlertLogData({required this.planned, required this.fired});
  final List<AlertLogRow> planned;
  final List<AlertLogRow> fired;
}

/// Permission and alert health, for Alerts not arriving? (Reliability board).
class NativeStatus {
  const NativeStatus({
    this.sdk = 0,
    this.notifications = true,
    this.exactAlarms = true,
    this.battery = true,
    this.fullScreen = true,
    this.dnd = false,
    this.nextAlert,
    this.planEnds,
    this.available = false,
  });

  final int sdk;
  final bool notifications;
  final bool exactAlarms;

  /// Battery: "Unrestricted" (not optimised).
  final bool battery;
  final bool fullScreen;

  /// Do Not Disturb access, needed for auto-silent.
  final bool dnd;
  final DateTime? nextAlert;
  final DateTime? planEnds;

  /// False off Android (tests, iOS until its extras land).
  final bool available;

  factory NativeStatus.fromMap(Map<Object?, Object?> m) {
    DateTime? t(Object? v) => v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
    return NativeStatus(
      sdk: m['sdk'] as int? ?? 0,
      notifications: m['notifications'] as bool? ?? false,
      exactAlarms: m['exactAlarms'] as bool? ?? false,
      battery: m['battery'] as bool? ?? false,
      fullScreen: m['fullScreen'] as bool? ?? false,
      dnd: m['dnd'] as bool? ?? false,
      nextAlert: t(m['nextAlert']),
      planEnds: t(m['planEnds']),
      available: true,
    );
  }
}

/// The `app.prayertimes/native` channel (NativeBridge.kt). Every call is a
/// no-op where the native side isn't there.
class NativeApi {
  NativeApi([MethodChannel? channel]) : _ch = channel ?? const MethodChannel('app.prayertimes/native');

  final MethodChannel _ch;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    }
  }

  /// Native calls into Dart: `background` (work queued), `openRoute`. Update progress goes to [updateProgress].
  void listen(Future<void> Function(String method, Object? args) handler) {
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'updateProgress') {
        final m = call.arguments;
        if (m is Map) {
          _progress.add((
            phase: '${m['phase']}',
            done: (m['done'] as num?)?.toInt() ?? 0,
            total: (m['total'] as num?)?.toInt() ?? -1,
          ));
        }
        return;
      }
      await handler(call.method, call.arguments);
    });
  }

  static final _progress = StreamController<({String phase, int done, int total})>.broadcast();

  /// How far an update has got: phase `download`, `send` or `wait`, bytes done and total (-1 when unknown).
  Stream<({String phase, int done, int total})> get updateProgress => _progress.stream;

  Future<void> setPlan(Map<String, Object?> plan) => _call('setPlan', jsonEncode(plan));

  Future<List<Map<String, Object?>>> takeQueue() async {
    final raw = await _call<String>('takeQueue');
    if (raw == null) return const [];
    return [for (final e in jsonDecode(raw) as List) (e as Map).cast<String, Object?>()];
  }

  Future<void> backgroundDone() => _call('backgroundDone');

  /// Hands the native side the handle of [backgroundMain], so it can start the no-screen engine from it
  /// (a release build has no library to look up by name).
  Future<void> setBackgroundHandle(int handle) => _call('setBackgroundHandle', handle);

  /// The Alert log: the next planned events and what recently fired (null without the native side).
  Future<AlertLogData?> alertLog() async {
    final raw = await _call<String>('alertLog');
    if (raw == null) return null;
    final m = jsonDecode(raw) as Map<String, dynamic>;
    List<AlertLogRow> rows(Object? l) => [for (final e in (l as List? ?? const [])) AlertLogRow.fromJson(e as Map<String, dynamic>)];
    return AlertLogData(planned: rows(m['planned']), fired: rows(m['fired']));
  }

  /// Why the no-screen engine was started (boot, automation, location ...).
  Future<String> backgroundReason() async => await _call<String>('backgroundReason') ?? '';

  /// Whether the phone is in dark mode, as Android reports it. The no-screen engine has no window, so
  /// `platformBrightness` reads light there; null when the call fails.
  Future<bool?> systemIsDark() => _call<bool>('systemIsDark');

  Future<NativeStatus> status() async {
    final m = await _call<Map<Object?, Object?>>('status');
    return m == null ? const NativeStatus() : NativeStatus.fromMap(m);
  }

  /// The installed app's version name and code; null when the call fails (tests, no Android).
  Future<({String name, int code})?> appVersion() async {
    final m = await _call<Map<Object?, Object?>>('appVersion');
    final name = m?['name'], code = m?['code'];
    if (name is! String || code is! num) return null;
    return (name: name, code: code.toInt());
  }

  /// Downloads the watch app at [url] and sends it to the watch: `ready` (the watch confirmed it), `sent`
  /// (delivered, unconfirmed), `current`, `noWatch`, `downloadFailed`, `wrongFile` or `sendFailed`
  /// (`sendFailed` too when the call itself fails). Progress arrives on [updateProgress].
  Future<String> sendWatchUpdate({required String url, required String name, required int code}) async =>
      await _call<String>('sendWatchUpdate', jsonEncode({'url': url, 'name': name, 'code': code})) ?? 'sendFailed';

  /// Whether a watch is connected and the oldest version a connected watch reported (null when none did).
  Future<({bool connected, int? code, String? name})> watchVersion() async {
    final m = await _call<Map<Object?, Object?>>('watchVersion');
    final code = m?['code'];
    return (connected: m?['connected'] == true, code: code is num ? code.toInt() : null, name: m?['name'] as String?);
  }

  /// Downloads the phone app at [url] and installs it over this one: `started` (Android takes over, asking to
  /// confirm when it wants to), `needsPermission`, `downloadFailed`, `wrongFile` or `failed`.
  Future<String> installPhoneUpdate({required String url, required int code}) async =>
      await _call<String>('installPhoneUpdate', jsonEncode({'url': url, 'code': code})) ?? 'failed';

  /// Opens an https link in the browser; false when nothing could open it.
  Future<bool> openUrl(String url) async => await _call<bool>('openUrl', url) ?? false;

  /// `notifications`, `exactAlarms`, `battery`, `fullScreen`, `dnd`.
  Future<void> openSettings(String kind) => _call('openSettings', kind);

  Future<void> requestNotifications() => _call('requestNotifications');

  Future<void> testAlert(Map<String, Object?> event) => _call('testAlert', jsonEncode(event));

  Future<void> fireNow(Map<String, Object?> event) => _call('fireNow', jsonEncode(event));

  Future<void> stopAdhan() => _call('stopAdhan');

  /// Plays a bundled recording ([raw], a res/raw name) or a picked file ([uri]); returns its length in
  /// milliseconds, 0 when it can't play.
  Future<int> previewSound({String? raw, String? uri}) async =>
      await _call<int>('previewSound', jsonEncode({'raw': raw, 'uri': uri})) ?? 0;

  Future<void> stopPreview() => _call('stopPreview');

  /// Lets the user pick an audio file; returns its uri and name.
  Future<({String uri, String name})?> pickSound() async {
    final m = await _call<Map<Object?, Object?>>('pickSound');
    if (m == null) return null;
    return (uri: m['uri'] as String, name: m['name'] as String);
  }

  /// Lets the user pick a CSV or text file; returns its name and text.
  Future<({String name, String text})?> pickText() async {
    final m = await _call<Map<Object?, Object?>>('pickText');
    if (m == null) return null;
    return (name: m['name'] as String, text: m['text'] as String);
  }

  Future<String?> launchRoute() => _call<String>('launchRoute');

  /// One location fix with the device's zone and, when the geocoder knows
  /// it, the city. `error` is `permission` or `unavailable` on failure.
  /// Asks for location "all the time" for the background checks; true when they can run.
  Future<bool> backgroundLocation() async => await _call<bool>('backgroundLocation') ?? false;

  Future<Map<String, Object?>?> currentLocation() async =>
      (await _call<Map<Object?, Object?>>('currentLocation'))?.cast<String, Object?>();

  Future<String?> timeZone() => _call<String>('timeZone');

  /// Hands the home-screen widgets their data and redraws them.
  Future<void> setWidgetFeed(Map<String, Object?> feed) => _call('setWidgetFeed', jsonEncode(feed));

  /// Sends `app.prayertimes.MARKED` if automation is on (native checks).
  Future<void> broadcastMarked(Map<String, String> extras) => _call('broadcastMarked', extras);

  /// Answers a `MARKS` request as `MARKS_RESULT`: [json] is the hub's
  /// catch-up body, or [error] says why there is none.
  Future<void> broadcastMarks({String? json, String? error}) =>
      _call('broadcastMarks', {'json': ?json, 'error': ?error});

  /// The phone's name ("Pixel 9"), for the list of synced devices.
  Future<String?> deviceName() => _call<String>('deviceName');

  /// Opens the share sheet with a text file (CSV export).
  Future<void> shareFile(String name, String text, String mime) =>
      _call('shareFile', {'name': name, 'text': text, 'mime': mime});

  /// The same for a binary file (the monthly timetable PDF).
  Future<void> shareBytes(String name, Uint8List bytes, String mime) =>
      _call('shareFile', {'name': name, 'bytes': bytes, 'mime': mime});

  /// Turns the automation hooks on or off.
  Future<void> setAutomation(bool on) => _call('setAutomation', on);

  /// Asks for calendar access; true when granted.
  Future<bool> calendarPermission() async => await _call<bool>('calendarPermission') ?? false;

  /// Calendars events can go in: `{id, name, account, local}`.
  Future<List<Map<String, Object?>>> calendars() async => [
        for (final m in (await _call<List<Object?>>('calendars') ?? const [])) (m as Map).cast<String, Object?>(),
      ];

  /// Makes the calendar match these events (CalendarSync.kt).
  Future<void> syncCalendar(Map<String, Object?> plan) => _call('syncCalendar', jsonEncode(plan));

  /// Removes every event the app added.
  Future<void> clearCalendar() => _call('clearCalendar');

  /// Asks the launcher to add a widget: `next`, `today`, `countdown` or
  /// `tracker`. False when the launcher can't.
  Future<bool> pinWidget(String kind) async => await _call<bool>('pinWidget', kind) ?? false;
}
