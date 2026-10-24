/// Prayer-time rules (DESIGN.md §19). Labels match the Raycast extension.
library;

/// The school sets every rule below; new users start on Hanafi.
enum School { hanafi, shafii, maliki, hanbali, jafari }

/// Which time a prayer counts as late after.
enum LateAfter { endOfTime, endOfPreferred }

/// Calculation method: the sun's depression for Fajr and Isha (or Isha a set time after sunset), and
/// for Maghrib where the method has one. adhan's methods plus Ja'fari, as in the Raycast extension.
enum Method {
  /// University of Islamic Sciences, Karachi: Fajr 18°, Isha 18°.
  karachi(18, 18),

  /// Ja'fari (Leva Institute, Qom): Fajr 16°, Isha 14°, Maghrib 4°.
  jafari(16, 14, maghribAngle: 4),

  /// Muslim World League: Fajr 18°, Isha 17°.
  muslimWorldLeague(18, 17),

  /// Egyptian General Authority of Survey: Fajr 19.5°, Isha 17.5°.
  egyptian(19.5, 17.5),

  /// Umm al-Qura, Makkah: Fajr 18.5°, Isha 90 min after sunset.
  ummAlQura(18.5, 0, ishaMinutes: 90),

  /// Dubai: Fajr 18.2°, Isha 18.2°.
  dubai(18.2, 18.2),

  /// Moonsighting Committee: Fajr 18°, Isha 18°.
  moonsightingCommittee(18, 18),

  /// ISNA (North America): Fajr 15°, Isha 15°.
  northAmerica(15, 15),

  /// Kuwait: Fajr 18°, Isha 17.5°.
  kuwait(18, 17.5),

  /// Qatar: Fajr 18°, Isha 90 min after sunset.
  qatar(18, 0, ishaMinutes: 90),

  /// MUIS, Singapore: Fajr 20°, Isha 18°.
  singapore(20, 18),

  /// Institute of Geophysics, University of Tehran: Fajr 17.7°, Isha 14°, Maghrib 4.5°.
  tehran(17.7, 14, maghribAngle: 4.5),

  /// Diyanet, Turkey: Fajr 18°, Isha 17°.
  turkey(18, 17);

  const Method(this.fajrAngle, this.ishaAngle, {this.ishaMinutes, this.maghribAngle});

  final double fajrAngle;
  final double ishaAngle;

  /// Isha this many minutes after sunset instead of at an angle.
  final int? ishaMinutes;

  /// Maghrib once the sun is this far down (used when Maghrib waits for the eastern redness).
  final double? maghribAngle;
}

/// [method]: the calculation method's own angle (the default).
enum FajrStart { method, dawn18, dawn15, dawn19_5 }

enum FajrPreferred { lightSpreads, none }

enum DhuhrStart { transit, plus3, plus5 }

/// Until when Dhuhr is preferred, within its time. [shafiAsr]: the one-shadow Asr (Hanafi, whose Dhuhr
/// is valid until the two-shadow Asr); [asrStart]: Asr's start (Ja'fari, whose Dhuhr runs to sunset).
enum DhuhrPreferred { firstThird, firstHalf, hourBeforeAsr, shafiAsr, asrStart, none }

/// Where Dhuhr's valid time ends: at Asr, or at sunset (Ja'fari: Dhuhr and Asr share their time).
enum DhuhrEnd { asr, sunset }

enum AsrStart { oneShadow, twoShadows }

enum AsrPreferred { sunYellow, shadowTwice, none }

enum MaghribStart { sunset, easternRedness }

/// [method]: the calculation method's own angle or time (the default).
enum IshaStart { method, dusk18, dusk17, dusk15, after90 }

enum MaghribEnd { ishaStarts, redTwilight15, redTwilight12, islamicMidnight }

enum MaghribPreferred { starsAppear, shortWindow, ishaStarts, none }

enum IshaEnd { islamicMidnight, fajr }

enum IshaPreferred { islamicMidnight, firstThird, none }

/// Every rule that shapes a day's times. Use [PrayerRules.forSchool] and
/// override single rules with [copyWith] ("Rules for each prayer").
class PrayerRules {
  const PrayerRules({
    required this.school,
    required this.method,
    required this.lateAfter,
    required this.fajrStart,
    required this.fajrPreferred,
    required this.dhuhrStart,
    required this.asrStart,
    required this.asrPreferred,
    required this.maghribStart,
    required this.maghribEnd,
    required this.maghribPreferred,
    required this.ishaEnd,
    required this.ishaPreferred,
    this.dhuhrPreferred = DhuhrPreferred.none,
    this.dhuhrEnd = DhuhrEnd.asr,
    this.ishaStart = IshaStart.method,
    this.endingSoonMinutes = 30,
  });

  /// School defaults, as on the Calculation board.
  factory PrayerRules.forSchool(School school) {
    const base = PrayerRules(
      school: School.shafii,
      method: Method.karachi,
      lateAfter: LateAfter.endOfTime,
      fajrStart: FajrStart.method,
      fajrPreferred: FajrPreferred.lightSpreads,
      dhuhrStart: DhuhrStart.transit,
      asrStart: AsrStart.oneShadow,
      asrPreferred: AsrPreferred.shadowTwice,
      maghribStart: MaghribStart.sunset,
      maghribEnd: MaghribEnd.redTwilight15,
      maghribPreferred: MaghribPreferred.none,
      ishaEnd: IshaEnd.fajr,
      ishaPreferred: IshaPreferred.firstThird,
    );
    return switch (school) {
      School.shafii || School.hanbali => base.copyWith(school: school),
      School.maliki => base.copyWith(
          school: school,
          maghribPreferred: MaghribPreferred.shortWindow,
        ),
      // Hanafi (Raycast alignment, 25 Oct): Fajr has no earlier preferred end (isfar, prayed in the
      // light); Dhuhr is preferred until the one-shadow Asr and valid until the two-shadow Asr.
      School.hanafi => base.copyWith(
          school: school,
          fajrPreferred: FajrPreferred.none,
          dhuhrPreferred: DhuhrPreferred.shafiAsr,
          asrStart: AsrStart.twoShadows,
          asrPreferred: AsrPreferred.sunYellow,
          maghribEnd: MaghribEnd.ishaStarts,
          maghribPreferred: MaghribPreferred.starsAppear,
          ishaPreferred: IshaPreferred.islamicMidnight,
        ),
      // Ja'fari: Dhuhr valid until sunset, preferred until Asr starts.
      School.jafari => base.copyWith(
          school: school,
          method: Method.jafari,
          dhuhrEnd: DhuhrEnd.sunset,
          dhuhrPreferred: DhuhrPreferred.asrStart,
          fajrPreferred: FajrPreferred.none,
          maghribStart: MaghribStart.easternRedness,
          maghribEnd: MaghribEnd.islamicMidnight,
          ishaEnd: IshaEnd.islamicMidnight,
          ishaPreferred: IshaPreferred.none,
          asrPreferred: AsrPreferred.none,
        ),
    };
  }

  final School school;
  final Method method;
  final LateAfter lateAfter;
  final FajrStart fajrStart;
  final FajrPreferred fajrPreferred;
  final DhuhrStart dhuhrStart;
  final AsrStart asrStart;
  final AsrPreferred asrPreferred;
  final DhuhrPreferred dhuhrPreferred;
  final DhuhrEnd dhuhrEnd;
  final IshaStart ishaStart;
  final MaghribStart maghribStart;
  final MaghribEnd maghribEnd;
  final MaghribPreferred maghribPreferred;
  final IshaEnd ishaEnd;
  final IshaPreferred ishaPreferred;

  /// Length of the "Ending soon" window before the late boundary (10 to 60).
  final int endingSoonMinutes;

  PrayerRules copyWith({
    School? school,
    Method? method,
    LateAfter? lateAfter,
    FajrStart? fajrStart,
    FajrPreferred? fajrPreferred,
    DhuhrStart? dhuhrStart,
    AsrStart? asrStart,
    AsrPreferred? asrPreferred,
    DhuhrPreferred? dhuhrPreferred,
    DhuhrEnd? dhuhrEnd,
    IshaStart? ishaStart,
    MaghribStart? maghribStart,
    MaghribEnd? maghribEnd,
    MaghribPreferred? maghribPreferred,
    IshaEnd? ishaEnd,
    IshaPreferred? ishaPreferred,
    int? endingSoonMinutes,
  }) {
    return PrayerRules(
      school: school ?? this.school,
      method: method ?? this.method,
      lateAfter: lateAfter ?? this.lateAfter,
      fajrStart: fajrStart ?? this.fajrStart,
      fajrPreferred: fajrPreferred ?? this.fajrPreferred,
      dhuhrStart: dhuhrStart ?? this.dhuhrStart,
      asrStart: asrStart ?? this.asrStart,
      asrPreferred: asrPreferred ?? this.asrPreferred,
      dhuhrPreferred: dhuhrPreferred ?? this.dhuhrPreferred,
      dhuhrEnd: dhuhrEnd ?? this.dhuhrEnd,
      ishaStart: ishaStart ?? this.ishaStart,
      maghribStart: maghribStart ?? this.maghribStart,
      maghribEnd: maghribEnd ?? this.maghribEnd,
      maghribPreferred: maghribPreferred ?? this.maghribPreferred,
      ishaEnd: ishaEnd ?? this.ishaEnd,
      ishaPreferred: ishaPreferred ?? this.ishaPreferred,
      endingSoonMinutes: (endingSoonMinutes ?? this.endingSoonMinutes).clamp(10, 60),
    );
  }
}

/// "Rules for each prayer": single rules changed from the school's default,
/// stored as `{field: value}` (DESIGN.md §19).
extension RuleOverrides on PrayerRules {
  static const fields = [
    'method', 'lateAfter', 'fajrStart', 'fajrPreferred', 'dhuhrStart', 'dhuhrPreferred', 'asrStart', 'asrPreferred',
    'maghribStart', 'maghribEnd', 'maghribPreferred', 'ishaStart', 'ishaEnd', 'ishaPreferred', 'endingSoonMinutes',
  ];

  Object valueOf(String field) => switch (field) {
        'method' => method,
        'lateAfter' => lateAfter,
        'fajrStart' => fajrStart,
        'fajrPreferred' => fajrPreferred,
        'dhuhrStart' => dhuhrStart,
        'dhuhrPreferred' => dhuhrPreferred,
        'asrStart' => asrStart,
        'asrPreferred' => asrPreferred,
        'maghribStart' => maghribStart,
        'maghribEnd' => maghribEnd,
        'maghribPreferred' => maghribPreferred,
        'ishaStart' => ishaStart,
        'ishaEnd' => ishaEnd,
        'ishaPreferred' => ishaPreferred,
        'endingSoonMinutes' => endingSoonMinutes,
        _ => throw ArgumentError.value(field),
      };

  /// The school's rules with [overrides] applied. Unknown values are ignored.
  PrayerRules withOverrides(Map<String, Object?> overrides) {
    T? e<T extends Enum>(List<T> values, String field) =>
        values.where((v) => v.name == overrides[field]).firstOrNull;
    final ending = overrides['endingSoonMinutes'];
    return copyWith(
      method: e(Method.values, 'method'),
      lateAfter: e(LateAfter.values, 'lateAfter'),
      fajrStart: e(FajrStart.values, 'fajrStart'),
      fajrPreferred: e(FajrPreferred.values, 'fajrPreferred'),
      dhuhrStart: e(DhuhrStart.values, 'dhuhrStart'),
      dhuhrPreferred: e(DhuhrPreferred.values, 'dhuhrPreferred'),
      asrStart: e(AsrStart.values, 'asrStart'),
      asrPreferred: e(AsrPreferred.values, 'asrPreferred'),
      maghribStart: e(MaghribStart.values, 'maghribStart'),
      maghribEnd: e(MaghribEnd.values, 'maghribEnd'),
      maghribPreferred: e(MaghribPreferred.values, 'maghribPreferred'),
      ishaStart: e(IshaStart.values, 'ishaStart'),
      ishaEnd: e(IshaEnd.values, 'ishaEnd'),
      ishaPreferred: e(IshaPreferred.values, 'ishaPreferred'),
      endingSoonMinutes: ending is num ? ending.toInt() : null,
    );
  }
}
