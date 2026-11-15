/// Alert and auto-silent preferences (Notifications, Adhan sounds and
/// Auto-silent boards). Stored as JSON under the settings keys `alerts` and
/// `silent`, so a new field never needs a migration.
library;

/// Which alert slot a prayer uses. Friday's Dhuhr has its own (Jumu'ah).
enum AlertSlot {
  fajr,
  dhuhr,
  jumuah,
  asr,
  maghrib,
  isha;

  static AlertSlot? tryParse(Object? raw) => values.where((v) => v.name == raw).firstOrNull;
}

/// What plays at the prayer's start.
enum AlertType { adhan, beep, vibrate, silent }

/// The audio stream the adhan and alerts play on (DESIGN.md §11).
enum AlertStream { alarm, notification, media }

/// How the phone goes quiet for jamaat.
enum SilentMode { dnd, vibrate, silent }

T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) =>
    values.where((v) => v.name == raw).firstOrNull ?? fallback;

int _int(Object? raw, int fallback, {int min = 0, int max = 1 << 20}) {
  final v = raw is num ? raw.toInt() : fallback;
  return v.clamp(min, max);
}

/// What plays for an adhan alert when no sound file is chosen: the whole call
/// to prayer, or only the takbeer (the opening Allahu Akbar).
enum AdhanStyle { full, takbeer, hayya }

/// One prayer's alert.
class SlotAlert {
  const SlotAlert({this.type = AlertType.adhan, this.style = AdhanStyle.full, this.sound, this.soundName, this.headsUp = 10});

  final AlertType type;
  final AdhanStyle style;

  /// A `content://` sound the user picked, or null for the phone's alarm sound.
  final String? sound;
  final String? soundName;

  /// Minutes before jamaat (before the khutbah on Friday); 0 is off.
  final int headsUp;

  SlotAlert copyWith({AlertType? type, AdhanStyle? style, String? sound, String? soundName, int? headsUp, bool clearSound = false}) =>
      SlotAlert(
        type: type ?? this.type,
        style: style ?? this.style,
        sound: clearSound ? null : sound ?? this.sound,
        soundName: clearSound ? null : soundName ?? this.soundName,
        headsUp: headsUp ?? this.headsUp,
      );

  Map<String, Object?> toJson() => {'type': type.name, 'style': style.name, 'sound': sound, 'soundName': soundName, 'headsUp': headsUp};

  factory SlotAlert.fromJson(Object? raw, SlotAlert fallback) {
    if (raw is! Map) return fallback;
    return SlotAlert(
      type: _enum(AlertType.values, raw['type'], fallback.type),
      style: _enum(AdhanStyle.values, raw['style'], fallback.style),
      sound: raw['sound'] as String?,
      soundName: raw['soundName'] as String?,
      headsUp: _int(raw['headsUp'], fallback.headsUp, max: 120),
    );
  }
}

/// The one notification per prayer and when it turns into a live update (the status-bar chip).
/// The minutes match the Raycast extension's: heads-up 15, "just started" 5, jamaat reminder 10,
/// ending reminder 30; "before preferred" is new on both sides (15).
class LiveWindows {
  const LiveWindows({
    this.on = true,
    this.startBefore = 15,
    this.startAfter = 5,
    this.jamaatBefore = 10,
    this.preferredBefore = 15,
    this.endBefore = 30,
  });

  /// One changing notification per prayer (replaces the separate heads-up, "Did you pray?" and
  /// "Ending soon" notifications while on).
  final bool on;

  /// x1: live from this long before the prayer starts…
  final int startBefore;

  /// y1: …until this long after it starts; also how long it stays live after jamaat.
  final int startAfter;

  /// x2: live from this long before jamaat.
  final int jamaatBefore;

  /// x3: live from this long before the preferred time ends.
  final int preferredBefore;

  /// x4: live from this long before the prayer's time ends.
  final int endBefore;

  LiveWindows copyWith({bool? on, int? startBefore, int? startAfter, int? jamaatBefore, int? preferredBefore, int? endBefore}) =>
      LiveWindows(
        on: on ?? this.on,
        startBefore: startBefore ?? this.startBefore,
        startAfter: startAfter ?? this.startAfter,
        jamaatBefore: jamaatBefore ?? this.jamaatBefore,
        preferredBefore: preferredBefore ?? this.preferredBefore,
        endBefore: endBefore ?? this.endBefore,
      );

  Map<String, Object?> toJson() => {
        'on': on,
        'startBefore': startBefore,
        'startAfter': startAfter,
        'jamaatBefore': jamaatBefore,
        'preferredBefore': preferredBefore,
        'endBefore': endBefore,
      };

  factory LiveWindows.fromJson(Object? raw) {
    const d = LiveWindows();
    if (raw is! Map) return d;
    return LiveWindows(
      on: raw['on'] as bool? ?? d.on,
      startBefore: _int(raw['startBefore'], d.startBefore, max: 120),
      startAfter: _int(raw['startAfter'], d.startAfter, max: 120),
      jamaatBefore: _int(raw['jamaatBefore'], d.jamaatBefore, max: 120),
      preferredBefore: _int(raw['preferredBefore'], d.preferredBefore, max: 120),
      endBefore: _int(raw['endBefore'], d.endBefore, max: 180),
    );
  }
}

class AlertSettings {
  const AlertSettings({
    this.live = const LiveWindows(),
    this.slots = defaultSlots,
    this.stream = AlertStream.alarm,
    this.fajrAsAlarm = true,
    this.fullScreen = true,
    this.endingSoon = true,
    this.flipToStop = true,
    this.keepNotification = false,
    this.didYouPray = true,
    this.azanWithoutJamaat = true,
  });

  /// The Notifications board's defaults.
  static const defaultSlots = {
    AlertSlot.fajr: SlotAlert(headsUp: 15),
    AlertSlot.dhuhr: SlotAlert(headsUp: 10),
    AlertSlot.jumuah: SlotAlert(headsUp: 45),
    AlertSlot.asr: SlotAlert(headsUp: 10),
    AlertSlot.maghrib: SlotAlert(type: AlertType.beep, headsUp: 5),
    AlertSlot.isha: SlotAlert(headsUp: 10),
  };

  final Map<AlertSlot, SlotAlert> slots;
  final LiveWindows live;
  final AlertStream stream;

  /// "Fajr always as an alarm", so it can wake you.
  final bool fajrAsAlarm;

  /// Full-screen over the lock screen at prayer time.
  final bool fullScreen;

  /// "Ending soon" before a prayer counts as late, if not marked.
  final bool endingSoon;

  /// Turn the phone face down to stop the adhan.
  final bool flipToStop;

  /// The ongoing notification with the next prayer.
  final bool keepNotification;

  /// "Did you pray?" after the silent window, if not marked.
  final bool didYouPray;

  /// A prayer with no jamaat time plays its azan at the start.
  final bool azanWithoutJamaat;

  SlotAlert slot(AlertSlot s) => slots[s] ?? defaultSlots[s]!;

  /// The stream a slot plays on: Fajr can be forced to the alarm stream.
  AlertStream streamFor(AlertSlot s) => s == AlertSlot.fajr && fajrAsAlarm ? AlertStream.alarm : stream;

  AlertSettings copyWith({
    LiveWindows? live,
    Map<AlertSlot, SlotAlert>? slots,
    AlertStream? stream,
    bool? fajrAsAlarm,
    bool? fullScreen,
    bool? endingSoon,
    bool? flipToStop,
    bool? keepNotification,
    bool? didYouPray,
    bool? azanWithoutJamaat,
  }) =>
      AlertSettings(
        live: live ?? this.live,
        slots: slots ?? this.slots,
        stream: stream ?? this.stream,
        fajrAsAlarm: fajrAsAlarm ?? this.fajrAsAlarm,
        fullScreen: fullScreen ?? this.fullScreen,
        endingSoon: endingSoon ?? this.endingSoon,
        flipToStop: flipToStop ?? this.flipToStop,
        keepNotification: keepNotification ?? this.keepNotification,
        didYouPray: didYouPray ?? this.didYouPray,
        azanWithoutJamaat: azanWithoutJamaat ?? this.azanWithoutJamaat,
      );

  AlertSettings withSlot(AlertSlot s, SlotAlert a) => copyWith(slots: {...slots, s: a});

  Map<String, Object?> toJson() => {
        'live': live.toJson(),
        'slots': {for (final e in slots.entries) e.key.name: e.value.toJson()},
        'stream': stream.name,
        'fajrAsAlarm': fajrAsAlarm,
        'fullScreen': fullScreen,
        'endingSoon': endingSoon,
        'flipToStop': flipToStop,
        'keepNotification': keepNotification,
        'didYouPray': didYouPray,
        'azanWithoutJamaat': azanWithoutJamaat,
      };

  factory AlertSettings.fromJson(Object? raw) {
    const d = AlertSettings();
    if (raw is! Map) return d;
    final rawSlots = raw['slots'];
    return AlertSettings(
      live: LiveWindows.fromJson(raw['live']),
      slots: {
        for (final s in AlertSlot.values)
          s: SlotAlert.fromJson(rawSlots is Map ? rawSlots[s.name] : null, defaultSlots[s]!),
      },
      stream: _enum(AlertStream.values, raw['stream'], d.stream),
      fajrAsAlarm: raw['fajrAsAlarm'] as bool? ?? d.fajrAsAlarm,
      fullScreen: raw['fullScreen'] as bool? ?? d.fullScreen,
      endingSoon: raw['endingSoon'] as bool? ?? d.endingSoon,
      flipToStop: raw['flipToStop'] as bool? ?? d.flipToStop,
      keepNotification: raw['keepNotification'] as bool? ?? d.keepNotification,
      didYouPray: raw['didYouPray'] as bool? ?? d.didYouPray,
      azanWithoutJamaat: raw['azanWithoutJamaat'] as bool? ?? d.azanWithoutJamaat,
    );
  }
}

/// Auto-silent (AutoSilent board).
/// One prayer's own auto-silent rule: on or off, and its own minutes or the general ones.
class PrayerSilent {
  const PrayerSilent({this.on = true, this.custom = false, this.before = 2, this.after = 15});

  final bool on;

  /// Uses [before] and [after] instead of the general timing.
  final bool custom;
  final int before;
  final int after;

  PrayerSilent copyWith({bool? on, bool? custom, int? before, int? after}) => PrayerSilent(
        on: on ?? this.on,
        custom: custom ?? this.custom,
        before: (before ?? this.before).clamp(0, 30),
        after: (after ?? this.after).clamp(5, 60),
      );

  Map<String, Object?> toJson() => {'on': on, 'custom': custom, 'before': before, 'after': after};

  factory PrayerSilent.fromJson(Object? raw) {
    const d = PrayerSilent();
    if (raw is! Map) return d;
    return PrayerSilent(
      on: raw['on'] as bool? ?? d.on,
      custom: raw['custom'] as bool? ?? d.custom,
      before: _int(raw['before'], d.before, max: 30),
      after: _int(raw['after'], d.after, min: 5, max: 60),
    );
  }
}

class SilentSettings {
  const SilentSettings({
    this.prayers = const {},
    this.before = 2,
    this.after = 15,
    this.jumuahBeforeKhutbah = 15,
    this.jumuahAfterLast = 15,
    this.mode = SilentMode.dnd,
    this.onlyAtMasjid = false,
  });

  /// Minutes before jamaat; never before the adhan.
  final int before;

  /// Minutes after jamaat.
  final int after;

  /// Friday: from this many minutes before the khutbah…
  final int jumuahBeforeKhutbah;

  /// …until this many minutes after the last jamaat.
  final int jumuahAfterLast;
  final SilentMode mode;

  /// Skip it when you are not near your masjid.
  final bool onlyAtMasjid;

  /// Rules for single prayers, by key: fajr, dhuhr, asr, maghrib, isha, jumuah. A prayer not listed
  /// is silenced with the general timing.
  final Map<String, PrayerSilent> prayers;

  PrayerSilent ruleFor(String key) {
    final r = prayers[key] ?? PrayerSilent(before: before, after: after);
    return r.custom ? r : PrayerSilent(on: r.on, before: before, after: after);
  }

  SilentSettings withPrayer(String key, PrayerSilent rule) => SilentSettings(
        prayers: {...prayers, key: rule},
        before: before,
        after: after,
        jumuahBeforeKhutbah: jumuahBeforeKhutbah,
        jumuahAfterLast: jumuahAfterLast,
        mode: mode,
        onlyAtMasjid: onlyAtMasjid,
      );

  SilentSettings copyWith({
    int? before,
    int? after,
    int? jumuahBeforeKhutbah,
    int? jumuahAfterLast,
    SilentMode? mode,
    bool? onlyAtMasjid,
  }) =>
      SilentSettings(
        prayers: prayers,
        before: (before ?? this.before).clamp(0, 30),
        after: (after ?? this.after).clamp(5, 60),
        jumuahBeforeKhutbah: (jumuahBeforeKhutbah ?? this.jumuahBeforeKhutbah).clamp(0, 60),
        jumuahAfterLast: (jumuahAfterLast ?? this.jumuahAfterLast).clamp(5, 60),
        mode: mode ?? this.mode,
        onlyAtMasjid: onlyAtMasjid ?? this.onlyAtMasjid,
      );

  Map<String, Object?> toJson() => {
        'before': before,
        'after': after,
        'jumuahBeforeKhutbah': jumuahBeforeKhutbah,
        'jumuahAfterLast': jumuahAfterLast,
        'mode': mode.name,
        'onlyAtMasjid': onlyAtMasjid,
        'prayers': {for (final e in prayers.entries) e.key: e.value.toJson()},
      };

  factory SilentSettings.fromJson(Object? raw) {
    const d = SilentSettings();
    if (raw is! Map) return d;
    return SilentSettings(
      before: _int(raw['before'], d.before, max: 30),
      after: _int(raw['after'], d.after, min: 5, max: 60),
      jumuahBeforeKhutbah: _int(raw['jumuahBeforeKhutbah'], d.jumuahBeforeKhutbah, max: 60),
      jumuahAfterLast: _int(raw['jumuahAfterLast'], d.jumuahAfterLast, min: 5, max: 60),
      mode: _enum(SilentMode.values, raw['mode'], d.mode),
      onlyAtMasjid: raw['onlyAtMasjid'] as bool? ?? d.onlyAtMasjid,
      prayers: {
        if (raw['prayers'] is Map)
          for (final e in (raw['prayers'] as Map).entries) '${e.key}': PrayerSilent.fromJson(e.value),
      },
    );
  }
}
