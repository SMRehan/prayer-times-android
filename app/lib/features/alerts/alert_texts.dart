import '../../core/alerts/alert_plan.dart';
import '../../core/engine/prayer.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/format.dart';

/// [AlertTexts] from the app's localisations. Times are isolated LTR so
/// they keep their order in Urdu.
class LocalizedAlertTexts implements AlertTexts {
  LocalizedAlertTexts(this.l, {required this.urduNames, this.format = const TimeFormat()});

  final L l;

  /// Prayer names in Urdu (the default) or English.
  final bool urduNames;
  final TimeFormat format;

  @override
  // An Arabic name sits in an isolate so an English sentence around it keeps its order
  // ("عشاء ending soon", not "ending soon عشاء").
  String name(Prayer p, {required bool friday}) =>
      urduNames ? '\u2068${PrayerNames.ar(p.key, friday: friday)}\u2069' : PrayerNames.en(p.key, friday: friday);
  @override
  String nameUr(Prayer p, {required bool friday}) => PrayerNames.ar(p.key, friday: friday);
  @override
  String time(DateTime t) => ltr(format.time(t));
  @override
  String timeShort(DateTime t) => ltr(format.short(t));
  @override
  String duration(Duration d) => fmtDuration(l, d);

  @override
  String timeFor(String prayer) => l.alertTimeFor(prayer);
  @override
  String startedAt(String prayer, String time) => l.alertStartedAt(prayer, time);
  @override
  String jamaatAt(String time) => l.jamaatAt(time);
  @override
  String jamaatAtIn(String time, String duration) => l.alertJamaatAtIn(time, duration);
  @override
  String headsUpTitle(String prayer, String duration) => l.alertHeadsUpTitle(prayer, duration);
  @override
  String headsUpText(String jamaat, String from, String to) => l.alertHeadsUpText(jamaat, from, to);
  @override
  String headsUpTextNoSilent(String jamaat) => l.alertHeadsUpTextNoSilent(jamaat);
  @override
  String khutbahTitle(String duration) => l.alertKhutbahTitle(duration);
  @override
  String khutbahText(String khutbah, String jamaat) => l.alertKhutbahText(khutbah, jamaat);
  @override
  String silentFor(String prayer, String from, String to) => l.alertSilentFor(prayer, from, to);
  @override
  String silentNoAccess(String prayer) => l.alertSilentNoAccess(prayer);
  @override
  String silentNoAccessText() => l.alertSilentNoAccessText;
  @override
  String didYouPrayTitle(String prayer) => l.alertDidYouPray(prayer);
  @override
  String didYouPrayText(String prayer, String? preferred, String end) =>
      preferred == null ? l.alertDidYouPrayTextNoPref(prayer, end) : l.alertDidYouPrayText(prayer, preferred, end);
  @override
  String endingSoonTitle(String prayer) => l.alertEndingSoon(prayer);
  @override
  String endingSoonText(String lateAt) => l.alertEndingSoonText(lateAt);
  @override
  String barJamaatTitle(String prayer, String time) => l.barJamaatTitle(prayer, time);
  @override
  String barJamaatText(String jamaat, String? from, String? to) =>
      from == null || to == null ? l.alertHeadsUpTextNoSilent(jamaat) : l.barJamaatText(jamaat, from, to);
  @override
  String barNowTitle(String prayer) => l.barNowTitle(prayer);
  @override
  String barNowText(String? preferred, String end) =>
      preferred == null ? l.barNowTextNoPref(end) : l.barNowText(preferred, end);
  @override
  String barDislikedTitle(String prayer) => l.barDisliked(prayer);
  @override
  String barNotMarkedEnds(String prayer, String end) => l.barNotMarkedEnds(prayer, end);
  @override
  String barNextTitle(String prayer, String time) => l.barNext(prayer, time);
  @override
  String barMarkedText(String prayer, String status, String? nextJamaat) =>
      nextJamaat == null ? l.barMarkedNoJamaat(prayer, status) : l.barMarked(prayer, status, nextJamaat);
  @override
  String statusLabel(String status) => markLabel(l, status);
  @override
  String chipToJamaat() => l.chipToJamaat;
  @override
  String chipEnds(String prayer) => l.chipEnds(prayer);
  @override
  String chipTo(String prayer) => l.chipTo(prayer);
  @override
  String adhanPlaying() => l.adhanPlaying;
  @override
  String flipHint() => l.flipHint;
  @override
  String actionSnooze() => l.actionSnooze;
  @override
  String actionSkipSilence() => l.actionSkipSilence;
  @override
  String actionWithJamaat() => l.actionWithJamaat;
  @override
  String actionOnTime() => l.actionOnTime;
  @override
  String actionNotYet() => l.actionNotYet;
  @override
  String actionPrayed() => l.actionPrayed;
  @override
  String actionPrayedLate() => l.actionPrayedLate;
  @override
  String actionStop() => l.actionStop;
  @override
  String actionAlreadyPrayed() => l.actionAlreadyPrayed;
  @override
  String actionQibla() => l.actionQibla;
  @override
  String actionOpenToday() => l.actionOpenToday;
  @override
  String actionMadeUp() => l.actionMadeUp;
  @override
  String liveStartsAt(String prayer, String time) => l.liveStartsAt(prayer, time);
  @override
  String livePreferredUntil(String prayer, String time) => l.livePreferredUntil(prayer, time);
  @override
  String liveEnded(String prayer) => l.liveEnded(prayer);
  @override
  String liveEndedText() => l.liveEndedText;
  @override
  String liveNextTitle(String prayer, String time) => l.liveNextTitle(prayer, time);
}

/// A stored mark's label: With jamaat, On time, Late, Missed, Made up (qaza).
String markLabel(L l, String status) => switch (status) {
      'jamaat' => l.statusJamaat,
      'ontime' => l.statusOnTime,
      'late' => l.statusLate,
      'missed' => l.statusMissed,
      'madeup' => l.statusMadeUp,
      _ => status,
    };
