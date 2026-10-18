/// Prayer-time rules (DESIGN.md §19). Labels match the Raycast extension.
library;

/// The school sets every rule below; new users start on Hanafi.
enum School { hanafi, shafii, maliki, hanbali, jafari }

/// Which time a prayer counts as late after.
enum LateAfter { endOfTime, endOfPreferred }

/// Calculation method: twilight angles for Fajr and Isha.
enum Method {
  /// University of Islamic Sciences, Karachi: Fajr 18°, Isha 18°, Dhuhr +1 min.
  karachi,

  /// Ja'fari (Leva Institute, Qom): Fajr 16°, Isha 14°, Maghrib 4°.
  jafari,
}

enum FajrStart { dawn18, dawn15, dawn19_5 }

enum FajrPreferred { lightSpreads, none }

enum DhuhrStart { transit, plus3, plus5 }

enum AsrStart { oneShadow, twoShadows }

enum AsrPreferred { sunYellow, shadowTwice, none }

enum MaghribStart { sunset, easternRedness }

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
    this.endingSoonMinutes = 30,
  });

  /// School defaults, as on the Calculation board.
  factory PrayerRules.forSchool(School school) {
    const base = PrayerRules(
      school: School.shafii,
      method: Method.karachi,
      lateAfter: LateAfter.endOfTime,
      fajrStart: FajrStart.dawn18,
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
      School.hanafi => base.copyWith(
          school: school,
          asrStart: AsrStart.twoShadows,
          asrPreferred: AsrPreferred.sunYellow,
          maghribEnd: MaghribEnd.ishaStarts,
          maghribPreferred: MaghribPreferred.starsAppear,
          ishaPreferred: IshaPreferred.islamicMidnight,
        ),
      School.jafari => base.copyWith(
          school: school,
          method: Method.jafari,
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
      maghribStart: maghribStart ?? this.maghribStart,
      maghribEnd: maghribEnd ?? this.maghribEnd,
      maghribPreferred: maghribPreferred ?? this.maghribPreferred,
      ishaEnd: ishaEnd ?? this.ishaEnd,
      ishaPreferred: ishaPreferred ?? this.ishaPreferred,
      endingSoonMinutes: (endingSoonMinutes ?? this.endingSoonMinutes).clamp(10, 60),
    );
  }
}
