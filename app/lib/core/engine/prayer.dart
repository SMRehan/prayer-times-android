/// The times shown on Today, in order (DESIGN.md §13).
///
/// Five are prayers (fajr, dhuhr, asr, maghrib, isha); the rest are times,
/// not prayers, and get the small dot glyph.
enum TimeKey {
  imsak,
  fajr,
  sunrise,
  duha,
  dhuhr,
  asr,
  maghrib,
  isha,
  midnight,
  qiyam;

  /// Whether this is one of the five daily prayers.
  bool get isPrayer => Prayer.fromKey(this) != null;
}

/// The five daily prayers. Friday's Dhuhr is shown as Jumu'ah but keeps the
/// `dhuhr` key, so marks and sync keys never change (data-and-backup.md).
enum Prayer {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha;

  /// The [TimeKey] that starts this prayer.
  TimeKey get key => switch (this) {
        Prayer.fajr => TimeKey.fajr,
        Prayer.dhuhr => TimeKey.dhuhr,
        Prayer.asr => TimeKey.asr,
        Prayer.maghrib => TimeKey.maghrib,
        Prayer.isha => TimeKey.isha,
      };

  /// Maps a [TimeKey] to its prayer, or null for times that are not prayers.
  static Prayer? fromKey(TimeKey key) => switch (key) {
        TimeKey.fajr => Prayer.fajr,
        TimeKey.dhuhr => Prayer.dhuhr,
        TimeKey.asr => Prayer.asr,
        TimeKey.maghrib => Prayer.maghrib,
        TimeKey.isha => Prayer.isha,
        _ => null,
      };
}

/// English and Urdu names, as written on the boards.
class PrayerNames {
  const PrayerNames._();

  static const Map<TimeKey, (String en, String ar)> _names = {
    TimeKey.imsak: ('Imsak', 'إمساك'),
    TimeKey.fajr: ('Fajr', 'فجر'),
    TimeKey.sunrise: ('Sunrise', 'شروق'),
    TimeKey.duha: ('Duha', 'ضحى'),
    TimeKey.dhuhr: ('Dhuhr', 'ظهر'),
    TimeKey.asr: ('Asr', 'عصر'),
    TimeKey.maghrib: ('Maghrib', 'مغرب'),
    TimeKey.isha: ('Isha', 'عشاء'),
    TimeKey.midnight: ('Midnight', 'منتصف الليل'),
    TimeKey.qiyam: ('Qiyam', 'قيام الليل'),
  };

  /// English name; Dhuhr reads "Jumu'ah" on Fridays.
  static String en(TimeKey key, {bool friday = false}) =>
      key == TimeKey.dhuhr && friday ? "Jumu'ah" : _names[key]!.$1;

  /// Arabic name; Dhuhr reads جمعة on Fridays.
  static String ar(TimeKey key, {bool friday = false}) =>
      key == TimeKey.dhuhr && friday ? 'جمعة' : _names[key]!.$2;
}
