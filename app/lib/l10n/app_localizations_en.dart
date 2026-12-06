// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get navLabel => 'Main';

  @override
  String get tabToday => 'Today';

  @override
  String get tabQibla => 'Qibla';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabReminders => 'Reminders';

  @override
  String get tabMore => 'More';

  @override
  String calendarOwed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prayers',
      one: '1 prayer',
    );
    return 'Calendar, $_temp0 to make up';
  }

  @override
  String get currentPrayer => 'Current prayer';

  @override
  String get nextPrayer => 'Next prayer';

  @override
  String get todaysTimes => 'Today\'s times';

  @override
  String started(String time) {
    return 'Started $time';
  }

  @override
  String starts(String time) {
    return 'Starts $time';
  }

  @override
  String get jamaat => 'Jamaat';

  @override
  String jamaatIn(String duration) {
    return 'Jamaat in $duration';
  }

  @override
  String get jamaatNow => 'Jamaat now';

  @override
  String jamaatWas(String time) {
    return 'Jamaat was $time';
  }

  @override
  String minutes(int m) {
    return '$m min';
  }

  @override
  String hoursMinutes(int h, int m) {
    return '$h h $m min';
  }

  @override
  String get adhanOn => 'Adhan on';

  @override
  String get adhanOff => 'Adhan off';

  @override
  String get adhanOnShort => 'On';

  @override
  String get adhanOffShort => 'Off';

  @override
  String get adhanOnAria => 'Adhan is on. Change in Notifications';

  @override
  String get adhanOffAria => 'Adhan is off. Change in Notifications';

  @override
  String silentWindow(String from, String to) {
    return 'Silent $from to $to';
  }

  @override
  String silentWindowShort(String from, String to) {
    return '$from to $to';
  }

  @override
  String get silentOff => 'Silent off';

  @override
  String silentOnAria(String from, String to) {
    return 'Auto-silent is on, $from to $to. Change in Auto-silent';
  }

  @override
  String get silentOffAria => 'Auto-silent is off. Change in Auto-silent';

  @override
  String markPrayed(String prayer) {
    return 'Mark $prayer prayed';
  }

  @override
  String markedJamaat(String prayer) {
    return '$prayer with jamaat. 27 times the reward';
  }

  @override
  String markedOnTime(String prayer) {
    return '$prayer prayed on time';
  }

  @override
  String markedLate(String prayer) {
    return '$prayer marked late';
  }

  @override
  String undoMark(String prayer) {
    return 'Undo $prayer';
  }

  @override
  String get colPrayer => 'Prayer';

  @override
  String get colStart => 'Start';

  @override
  String get colJamaat => 'Jamaat';

  @override
  String get colEnds => 'Ends';

  @override
  String get colPreferred => 'Preferred';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get preferredUntil => 'Preferred until';

  @override
  String get onTimeUntil => 'On time until';

  @override
  String get ends => 'Ends';

  @override
  String endsAt(String time) {
    return 'Ends $time';
  }

  @override
  String preferredUntilAt(String time) {
    return 'Preferred until $time';
  }

  @override
  String jamaatAt(String time) {
    return 'Jamaat $time';
  }

  @override
  String dislikedEndsIn(String duration) {
    return 'Disliked · ends in $duration';
  }

  @override
  String endingSoon(String duration) {
    return 'Ending soon · $duration left';
  }

  @override
  String phaseAria(String prayer, String pref, String end) {
    return '$prayer is preferred until $pref, then disliked, and ends at $end';
  }

  @override
  String phaseAriaNoPref(String prayer, String end) {
    return '$prayer ends at $end';
  }

  @override
  String toSunset(String duration) {
    return '$duration to sunset';
  }

  @override
  String get sunsetNow => 'Sunset now';

  @override
  String get afterSunset => 'After sunset';

  @override
  String get sunAndMoon => 'Sun and moon';

  @override
  String get prevDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get pickDate => 'Choose a date';

  @override
  String get backToday => 'Today';

  @override
  String inDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'in $n days',
      one: 'tomorrow',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: 'yesterday',
    );
    return '$_temp0';
  }

  @override
  String expected(String date) {
    return '$date, expected';
  }

  @override
  String get noReminders => 'No reminders yet';

  @override
  String get allReminders => 'All reminders';

  @override
  String chooseCity(String city) {
    return '$city. Change location';
  }

  @override
  String comingIn(int n) {
    return 'Coming in milestone $n';
  }

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get prayerTimeRules => 'Prayer time rules';

  @override
  String get school => 'School';

  @override
  String get prayerNames => 'Prayer names';

  @override
  String get namesUrdu => 'Urdu';

  @override
  String get namesEnglish => 'English';

  @override
  String get interface => 'Interface language';

  @override
  String get themeClassic => 'Classic';

  @override
  String get themeWhite => 'White';

  @override
  String get themeDynamic => 'Dynamic';

  @override
  String get themeNight => 'Night';

  @override
  String get themeBlack => 'Black';

  @override
  String get schoolHanafi => 'Hanafi';

  @override
  String get schoolShafii => 'Shafi\'i';

  @override
  String get schoolMaliki => 'Maliki';

  @override
  String get schoolHanbali => 'Hanbali';

  @override
  String get schoolJafari => 'Ja\'fari (Shia)';

  @override
  String qiblaEmpty(String city, String bearing) {
    return 'The compass comes in milestone 5. Qibla from $city: $bearing° from north.';
  }

  @override
  String get calendarEmpty => 'Mark a prayer on Today and it shows here.';

  @override
  String get remindersEmpty =>
      'Add a reminder timed from a prayer, like leaving 10 minutes before jamaat.';

  @override
  String alertTimeFor(Object prayer) {
    return 'Time for $prayer';
  }

  @override
  String alertStartedAt(Object prayer, Object time) {
    return '$prayer, $time';
  }

  @override
  String alertJamaatAtIn(Object time, Object duration) {
    return 'Jamaat $time · in $duration';
  }

  @override
  String alertHeadsUpTitle(Object prayer, Object duration) {
    return '$prayer jamaat in $duration';
  }

  @override
  String alertHeadsUpText(Object jamaat, Object from, Object to) {
    return 'Jamaat $jamaat. Phone goes silent $from to $to; starred contacts still ring.';
  }

  @override
  String alertHeadsUpTextNoSilent(Object jamaat) {
    return 'Jamaat $jamaat.';
  }

  @override
  String alertKhutbahTitle(Object duration) {
    return 'Jumu\'ah khutbah in $duration';
  }

  @override
  String alertKhutbahText(Object khutbah, Object jamaat) {
    return 'Khutbah $khutbah, jamaat $jamaat.';
  }

  @override
  String alertSilentFor(Object prayer, Object from, Object to) {
    return 'Silent for $prayer jamaat, $from to $to';
  }

  @override
  String alertDidYouPray(Object prayer) {
    return 'Did you pray $prayer?';
  }

  @override
  String alertDidYouPrayText(Object preferred, Object prayer, Object end) {
    return 'Sound is back on. Preferred until $preferred; $prayer ends at $end.';
  }

  @override
  String alertDidYouPrayTextNoPref(Object prayer, Object end) {
    return 'Sound is back on. $prayer ends at $end.';
  }

  @override
  String alertEndingSoon(Object prayer) {
    return '$prayer ending soon';
  }

  @override
  String alertEndingSoonText(Object time) {
    return 'Not marked yet. Counts as late after $time.';
  }

  @override
  String barJamaatTitle(Object prayer, Object time) {
    return '$prayer jamaat $time';
  }

  @override
  String barJamaatText(Object jamaat, Object from, Object to) {
    return 'Jamaat $jamaat. Silent $from to $to.';
  }

  @override
  String barNowTitle(Object prayer) {
    return '$prayer now';
  }

  @override
  String barNowText(Object preferred, Object end) {
    return 'Preferred until $preferred. Ends $end.';
  }

  @override
  String barNowTextNoPref(Object end) {
    return 'Ends $end.';
  }

  @override
  String barDisliked(Object prayer) {
    return '$prayer, preferred time over';
  }

  @override
  String barNotMarkedEnds(Object prayer, Object end) {
    return 'Not marked yet. $prayer ends at $end.';
  }

  @override
  String barNext(Object prayer, Object time) {
    return 'Next: $prayer $time';
  }

  @override
  String barMarked(Object prayer, Object status, Object jamaat) {
    return '$prayer: $status. Jamaat $jamaat.';
  }

  @override
  String barMarkedNoJamaat(Object prayer, Object status) {
    return '$prayer: $status.';
  }

  @override
  String get chipToJamaat => 'to jamaat';

  @override
  String chipEnds(Object prayer) {
    return '$prayer ends';
  }

  @override
  String chipTo(Object prayer) {
    return 'to $prayer';
  }

  @override
  String get adhanPlaying => 'Adhan playing';

  @override
  String get flipHint => 'Or turn the phone face down to stop';

  @override
  String get actionSnooze => 'Snooze';

  @override
  String get actionSkipSilence => 'No silence';

  @override
  String get actionWithJamaat => 'Jamaat';

  @override
  String get actionOnTime => 'On time';

  @override
  String get actionNotYet => 'Not yet';

  @override
  String get actionPrayed => 'Prayed';

  @override
  String get actionPrayedLate => 'Late';

  @override
  String get actionStop => 'Stop';

  @override
  String get actionAlreadyPrayed => 'Prayed';

  @override
  String get actionQibla => 'Qibla';

  @override
  String get actionOpenToday => 'Today';

  @override
  String get statusJamaat => 'With jamaat';

  @override
  String get statusOnTime => 'On time';

  @override
  String get statusLate => 'Late';

  @override
  String get statusMissed => 'Missed';

  @override
  String get statusMadeUp => 'Made up (qaza)';

  @override
  String get channelAdhan => 'Adhan';

  @override
  String get channelHeadsUp => 'Jamaat heads-up';

  @override
  String get channelPrompts => 'Did you pray and ending soon';

  @override
  String get channelBar => 'Prayer notification';

  @override
  String get channelSilent => 'Auto-silent';

  @override
  String get notifications => 'Notifications';

  @override
  String get autoSilent => 'Auto-silent';

  @override
  String get adhanAndAlerts => 'Adhan and alerts';

  @override
  String get adhanAndAlertsNote => 'At each prayer\'s start, and before jamaat';

  @override
  String get eachPrayer => 'Each prayer';

  @override
  String get typeAdhan => 'Adhan';

  @override
  String get typeBeep => 'Beep';

  @override
  String get typeVibrate => 'Vibrate';

  @override
  String get typeSilent => 'Silent';

  @override
  String get phoneAlarmSound => 'Built-in adhan';

  @override
  String headsUpBefore(String n) {
    return 'Heads-up $n min before jamaat';
  }

  @override
  String headsUpBeforeKhutbah(String n) {
    return 'Heads-up $n min before khutbah';
  }

  @override
  String get headsUpNone => 'No heads-up';

  @override
  String get playAs => 'Play the adhan and alerts as';

  @override
  String get streamAlarm => 'Alarm';

  @override
  String get streamAlarmVolume => 'Alarm volume';

  @override
  String get streamAlarmNote =>
      'Sounds even when the phone is on silent or vibrate, like an alarm clock. Swipe or turn the phone over to stop.';

  @override
  String get streamNotification => 'Notification';

  @override
  String get streamNotificationVolume => 'Notification volume';

  @override
  String get streamNotificationNote =>
      'Follows your ringer: quiet when the phone is on silent or vibrate, like a message.';

  @override
  String get streamMedia => 'Music';

  @override
  String get streamMediaVolume => 'Media volume';

  @override
  String get streamMediaNote =>
      'Plays like music: through headphones, Bluetooth or the car, and pauses what you are listening to.';

  @override
  String get fajrAsAlarm => 'Fajr always as an alarm';

  @override
  String get fajrAsAlarmNote => 'So it can wake you whatever you pick above';

  @override
  String get fullScreen => 'Full-screen at prayer time';

  @override
  String get fullScreenNote => 'Over the lock screen, like an alarm';

  @override
  String get endingSoonToggle => 'Ending soon';

  @override
  String get endingSoonNote => 'Before a prayer counts as late, if not marked';

  @override
  String get flipToStop => 'Turn over to stop the adhan';

  @override
  String get flipToStopNote => 'Place the phone face down';

  @override
  String get keepNotification => 'Keep prayer notification';

  @override
  String get keepNotificationNote => 'Next prayer stays in the status bar';

  @override
  String get didYouPrayToggle => 'Did you pray?';

  @override
  String get didYouPrayNote => 'After the silent window, if not marked';

  @override
  String soundFor(String prayer) {
    return 'Sound for $prayer';
  }

  @override
  String get sound => 'Sound';

  @override
  String get playSound => 'Play';

  @override
  String get stopSound => 'Stop';

  @override
  String get chooseSoundFile => 'Choose a sound file';

  @override
  String get useAlarmSound => 'Use the phone\'s alarm sound';

  @override
  String get headsUp => 'Heads-up';

  @override
  String get beforeJamaat => 'Before jamaat';

  @override
  String get beforeKhutbah => 'Before khutbah';

  @override
  String get offLabel => 'Off';

  @override
  String minutesShort(String n) {
    return '$n min';
  }

  @override
  String get playTest => 'Play a test now';

  @override
  String get decrease => 'Less';

  @override
  String get increase => 'More';

  @override
  String get silenceForJamaat => 'Silence for jamaat';

  @override
  String get silenceForJamaatNote =>
      'Timed from each jamaat, not the prayer start';

  @override
  String get todayHeading => 'Today';

  @override
  String get silentDone => 'Done';

  @override
  String get silentLater => 'Later';

  @override
  String get silentNow => 'Now';

  @override
  String silentInMin(String duration) {
    return 'In $duration';
  }

  @override
  String get silentStart => 'Start';

  @override
  String silentStartNote(String n) {
    return '$n min before jamaat, never before the adhan';
  }

  @override
  String get silentStay => 'Stay silent';

  @override
  String silentStayNote(String n) {
    return '$n min after jamaat';
  }

  @override
  String get silentJumuahBefore => 'Jumu\'ah, before khutbah';

  @override
  String get silentJumuahAfter => 'Jumu\'ah, after the last jamaat';

  @override
  String get silentMode => 'Mode';

  @override
  String get modeDnd => 'Do Not Disturb';

  @override
  String get modeVibrate => 'Vibrate';

  @override
  String get modeSilent => 'Silent';

  @override
  String get dndAllowed =>
      'Do Not Disturb access allowed. The adhan and your alarms always sound.';

  @override
  String get dndNeeded => 'Auto-silent needs Do Not Disturb access.';

  @override
  String get allow => 'Allow';

  @override
  String get allowed => 'Allowed';

  @override
  String get reliability => 'Alerts not arriving?';

  @override
  String get permNotifications => 'Notifications';

  @override
  String get permExactAlarms => 'Alarms at exact times';

  @override
  String get permBattery => 'Battery: unrestricted';

  @override
  String get permFullScreen => 'Full-screen alerts';

  @override
  String get permDnd => 'Do Not Disturb access';

  @override
  String nextAlertAt(String time) {
    return 'Next alert $time';
  }

  @override
  String get noAlertsPlanned => 'No alerts planned';

  @override
  String get timing => 'Timing';

  @override
  String howDidYouPray(String prayer) {
    return 'How did you pray $prayer?';
  }

  @override
  String markSheetWhen(String day, String start, String end) {
    return '$day, $start to $end';
  }

  @override
  String get removeMark => 'Remove mark';

  @override
  String markedMadeUp(String prayer) {
    return '$prayer marked made up (qaza)';
  }

  @override
  String markedMissed(String prayer) {
    return '$prayer marked missed';
  }

  @override
  String markedRemoved(String prayer) {
    return '$prayer mark removed';
  }

  @override
  String get choiceJamaatNote => '27 times the reward';

  @override
  String get choiceLateNote =>
      'After its preferred time, still within its time';

  @override
  String get choiceMadeUpNote => 'Prayed after its time ended';

  @override
  String get choiceMissedNote => 'Not prayed yet. Adds it to the make-up list';

  @override
  String get cancel => 'Cancel';

  @override
  String get tabWeek => 'Week';

  @override
  String get tabMonth => 'Month';

  @override
  String get tabYear => 'Year';

  @override
  String rangeTo(String from, String to) {
    return '$from to $to';
  }

  @override
  String get weekHint =>
      'Tap a prayer to mark how you prayed it, or a date to open that day. On Fridays the second column is Jumu’ah.';

  @override
  String get dayToday => 'Today';

  @override
  String get zeroDayNote =>
      'Nothing marked as prayed. Mark what you prayed, or add the rest to make up.';

  @override
  String get addRestToMakeUp => 'Add the rest to make up';

  @override
  String get openOnToday => 'Open on Today';

  @override
  String get yearHint =>
      'Each square is a day. Darker means more prayers prayed; red is a day with none.';

  @override
  String get makeUpTitle => 'To make up';

  @override
  String get madeUpAction => 'Made up';

  @override
  String get madeUpRecently => 'Made up recently';

  @override
  String get makeUpNote =>
      'A made-up prayer stays in your record as made up, on every device that shares it.';

  @override
  String get makeUpEmpty => 'Nothing to make up.';

  @override
  String prayerOnDay(String prayer, String day) {
    return '$prayer, $day';
  }

  @override
  String get notYetMarked => 'Not marked';

  @override
  String get laterToday => 'Later';

  @override
  String owedLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prayers to make up',
      one: '1 prayer to make up',
    );
    return '$_temp0';
  }

  @override
  String owedOldestFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prayers',
      one: '1 prayer',
    );
    return '$_temp0, oldest first';
  }

  @override
  String monthSummary(int prayed, int total, int jamaat) {
    return '$prayed of $total prayed, $jamaat with jamaat';
  }

  @override
  String get schoolSetsEvery =>
      'School (sets every rule; new users start on Hanafi)';

  @override
  String get schoolNoteHanafi =>
      'Asr at two shadow lengths; Maghrib until Isha starts';

  @override
  String get schoolNoteShafii =>
      'Asr at one shadow length; Maghrib until the red twilight';

  @override
  String get schoolNoteMaliki =>
      'Asr at one shadow length; a short preferred Maghrib';

  @override
  String get schoolNoteHanbali =>
      'Asr at one shadow length; Maghrib until the red twilight';

  @override
  String get schoolNoteJafari =>
      'Maghrib when the eastern redness is gone; until Islamic midnight';

  @override
  String todayWith(String city, String school) {
    return 'Today in $city with $school';
  }

  @override
  String get lateAfterLabel => 'Counts as late after';

  @override
  String get lateEndOfTime => 'End of the prayer’s time';

  @override
  String get lateEndOfPreferred => 'End of its preferred time';

  @override
  String get lateWarn =>
      'With this default, Late is never used: a prayer after its time is Made up (qaza).';

  @override
  String get methodLabel => 'Calculation method';

  @override
  String get methodKarachi =>
      'University of Islamic Sciences, Karachi (18°, 18°)';

  @override
  String get methodJafari => 'Jafari, Leva Institute, Qom (16°, 14°)';

  @override
  String get rulesEachPrayer => 'Rules for each prayer';

  @override
  String get allOnDefault => 'All on school default';

  @override
  String nChanged(String n) {
    return '$n changed';
  }

  @override
  String rulesIntro(String school) {
    return 'School: $school. Change only what your masjid does differently.';
  }

  @override
  String schoolDefault(String value) {
    return 'School default ($value)';
  }

  @override
  String get tagSchool => 'School';

  @override
  String get tagChanged => 'Changed';

  @override
  String get ruleStartsAt => 'Starts at';

  @override
  String get rulePreferredUntil => 'Preferred until';

  @override
  String get ruleEndsAt => 'Ends at';

  @override
  String get rulesPhaseNote =>
      'After a prayer’s preferred time it is disliked until it ends; Today shows that part in amber. The ending-soon time before it counts as late shows in red.';

  @override
  String get optDawn18 => 'Dawn, sun 18° below';

  @override
  String get optDawn15 => 'Dawn, sun 15° below';

  @override
  String get optDawn19_5 => 'Dawn, sun 19.5° below';

  @override
  String get optLightSpreads => 'Light spreads, about 30 min before sunrise';

  @override
  String get optNoPreferred => 'No preferred end';

  @override
  String get optTransit => 'Sun passes its highest point';

  @override
  String get optPlus3 => '3 min after, to be safe';

  @override
  String get optPlus5 => '5 min after, to be safe';

  @override
  String get optOneShadow => 'One shadow length';

  @override
  String get optTwoShadows => 'Two shadow lengths';

  @override
  String get optSunYellow => 'Sun turns yellow, about 20 min before sunset';

  @override
  String get optShadowTwice => 'Shadow twice its length';

  @override
  String get optSunset => 'Sunset';

  @override
  String get optEasternRedness => 'Eastern redness gone';

  @override
  String get optIshaStarts => 'Isha starts';

  @override
  String get optRed15 => 'Red twilight gone, 15°';

  @override
  String get optRed12 => 'Red twilight gone, 12° (cautious)';

  @override
  String get optMidnight => 'Islamic midnight';

  @override
  String get optStarsAppear => 'Stars appear, about 35 min after sunset';

  @override
  String get optShortWindow => 'Short window, about 25 min after sunset';

  @override
  String get optFajr => 'Fajr';

  @override
  String get optFirstThird => 'First third of the night';

  @override
  String get ruleFajrEndsSunrise => 'Sunrise';

  @override
  String get ruleDhuhrEndsAsr => 'Asr starts (Asr rule below)';

  @override
  String get ruleAsrEndsSunset => 'Sunset';

  @override
  String get jamaatTimes => 'Jamaat times';

  @override
  String get masjidName => 'Masjid name';

  @override
  String get masjidNameHint => 'For example Masjid Tooba';

  @override
  String get jamaatIntro =>
      'Times come from these rules. The jamaat heads-up and auto-silent move when a time changes.';

  @override
  String get noJamaat => 'No jamaat time';

  @override
  String ruleFixedAt(String time) {
    return 'Fixed at $time';
  }

  @override
  String ruleAfterStart(String n) {
    return '$n min after the start';
  }

  @override
  String ruleBeforeEnd(String n) {
    return '$n min before the end';
  }

  @override
  String ruleBeforeSunrise(String n) {
    return '$n min before sunrise';
  }

  @override
  String ruleWeekly(String n) {
    return 'Weekly: latest start that week + $n min';
  }

  @override
  String roundedDown(String n) {
    return 'Rounded down to $n';
  }

  @override
  String roundedUp(String n) {
    return 'Rounded up to $n';
  }

  @override
  String roundedNearest(String n) {
    return 'Rounded to $n';
  }

  @override
  String get noRounding => 'No rounding';

  @override
  String atLeastAfter(String n) {
    return 'at least $n min after the start';
  }

  @override
  String jumuahRule(String khutbah, String jamaats) {
    return 'Khutbah $khutbah, jamaat $jamaats';
  }

  @override
  String get jumuahSameAsDhuhr => 'Same as Dhuhr';

  @override
  String get howMasjidSets => 'How the masjid sets it';

  @override
  String get kindFixed => 'Fixed time';

  @override
  String get kindFixedNote => 'Same clock time every day';

  @override
  String get kindAfter => 'After the adhan';

  @override
  String get kindAfterNote => 'Minutes after the start time';

  @override
  String get kindBefore => 'Before the end';

  @override
  String get kindBeforeNote =>
      'Minutes before the prayer ends (sunrise for Fajr)';

  @override
  String get kindWeekly => 'Weekly';

  @override
  String get kindWeeklyNote =>
      'One time per week, from that week’s latest start';

  @override
  String get kindNone => 'No jamaat';

  @override
  String get kindNoneNote => 'No heads-up or auto-silent for this prayer';

  @override
  String get timeLabel => 'Time';

  @override
  String get minutesLabel => 'Minutes';

  @override
  String get roundResult => 'Round the result';

  @override
  String get roundOff => 'Off';

  @override
  String get roundDown => 'Down';

  @override
  String get roundNearest => 'Nearest';

  @override
  String get roundUp => 'Up';

  @override
  String get limits => 'Limits';

  @override
  String get neverBefore => 'Never before';

  @override
  String get neverAfter => 'Never after';

  @override
  String get minAfterAdhan => 'At least this long after the adhan';

  @override
  String minAfterAdhanNote(String n) {
    return '$n min, time for the sunnah prayers';
  }

  @override
  String get next14Days => 'Next 14 days';

  @override
  String get changesTag => 'Changes';

  @override
  String saveRule(String prayer) {
    return 'Save $prayer rule';
  }

  @override
  String jamaatRuleTitle(String prayer) {
    return '$prayer jamaat';
  }

  @override
  String get khutbah => 'Khutbah';

  @override
  String jamaatN(String n) {
    return 'Jamaat $n';
  }

  @override
  String get addJamaat => 'Add a jamaat';

  @override
  String get removeLabel => 'Remove';

  @override
  String get jumuahHasOwn => 'Jumu’ah has its own times';

  @override
  String get setTime => 'Set';

  @override
  String get locations => 'Locations';

  @override
  String get currentPlace => 'Current place';

  @override
  String coordsZone(String lat, String lon, String zone) {
    return '$lat, $lon, $zone';
  }

  @override
  String get updateAutomatically => 'Update automatically';

  @override
  String get updateAutomaticallyNote =>
      'Checks your location 30 min before each prayer';

  @override
  String get saved => 'Saved';

  @override
  String get addPlace => 'Add a place';

  @override
  String get searchCity => 'Search a city';

  @override
  String get searchHint => 'City or country';

  @override
  String get useCurrentLocation => 'Use my current location';

  @override
  String get enterCoordinates => 'Enter coordinates';

  @override
  String get cities => 'Cities';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get placeName => 'Name';

  @override
  String get useThese => 'Use these';

  @override
  String get locating => 'Finding where you are…';

  @override
  String get locationDenied =>
      'Location is off for this app. Search a city instead, or allow location in Android settings.';

  @override
  String get locationUnavailable =>
      'Could not find your location. Search a city instead.';

  @override
  String get noCities =>
      'No city found. Try another spelling, or enter coordinates.';

  @override
  String get myLocation => 'My location';

  @override
  String removePlace(String place) {
    return 'Remove $place';
  }

  @override
  String movedTo(String place) {
    return 'Times now for $place';
  }

  @override
  String get hijriDate => 'Hijri date';

  @override
  String hijriToday(String date) {
    return 'Today, $date';
  }

  @override
  String get follow => 'Follow';

  @override
  String get srcPakistan => 'Pakistan, Ruet-e-Hilal Committee';

  @override
  String get srcPakistanNote =>
      'The date in Pakistani newspapers, announced after the moon sighting on the evening of the 29th. Until then the app shows the expected date.';

  @override
  String get srcCalculated => 'Calculated';

  @override
  String get srcCalculatedNote =>
      'The tabular calendar: known years ahead, good for planning; often a day ahead of sighting.';

  @override
  String get adjustByHand => 'Adjust by hand';

  @override
  String get adjustByHandNote => 'If your masjid or local committee differs';

  @override
  String adjustDays(String n) {
    return '$n days';
  }

  @override
  String get newDateAtMaghrib => 'New date at Maghrib';

  @override
  String get newDateAtMaghribNote => 'The Hijri day begins at sunset';

  @override
  String get moreSettings => 'Settings';

  @override
  String get groupPrayerTimes => 'Prayer times';

  @override
  String get groupAlerts => 'Alerts';

  @override
  String get groupLook => 'Look and language';

  @override
  String get groupAbout => 'About';

  @override
  String get atJamaat => 'At jamaat';

  @override
  String get masjidTimetable => 'Masjid rules';

  @override
  String get setUpAgain => 'Set up again';

  @override
  String get sunAndMoonRow => 'Sun and moon';

  @override
  String get youFace => 'You face';

  @override
  String get turnLeft => 'Turn left';

  @override
  String get turnRight => 'Turn right';

  @override
  String get facingQibla => 'Facing the Qibla';

  @override
  String qiblaFrom(String deg, String dir) {
    return 'Qibla $deg° from true north, $dir';
  }

  @override
  String kmToKaaba(String city, String km) {
    return '$city, $km km to the Kaaba';
  }

  @override
  String get accuracyGood =>
      'Accuracy good. Hold the phone flat; keep it away from metal.';

  @override
  String get accuracyLow =>
      'Accuracy low. Move the phone in a figure 8 a few times.';

  @override
  String get holdFlat => 'Hold the phone flat.';

  @override
  String noCompass(String deg) {
    return 'This phone has no compass. Face $deg° from north: use the sun or a paper compass.';
  }

  @override
  String get dirN => 'north';

  @override
  String get dirNE => 'north-east';

  @override
  String get dirE => 'east';

  @override
  String get dirSE => 'south-east';

  @override
  String get dirS => 'south';

  @override
  String get dirSW => 'south-west';

  @override
  String get dirW => 'west';

  @override
  String get dirNW => 'north-west';

  @override
  String skyTitle(String place, String day) {
    return '$place, $day';
  }

  @override
  String get sunLabel => 'Sun';

  @override
  String sunUp(String deg) {
    return '$deg° above the horizon';
  }

  @override
  String sunDown(String deg) {
    return '$deg° below the horizon';
  }

  @override
  String get shadowLabel => 'A person’s shadow';

  @override
  String shadowTimes(String x) {
    return '$x times their height';
  }

  @override
  String get shadowNone => 'No shadow: the sun is down';

  @override
  String get moonLabel => 'Moon';

  @override
  String moonPhaseLine(String phase, String pct) {
    return '$phase, $pct% lit';
  }

  @override
  String get phaseNew => 'New moon';

  @override
  String get phaseWaxingCrescent => 'Waxing crescent';

  @override
  String get phaseFirstQuarter => 'First quarter';

  @override
  String get phaseWaxingGibbous => 'Waxing gibbous';

  @override
  String get phaseFull => 'Full moon';

  @override
  String get phaseWaningGibbous => 'Waning gibbous';

  @override
  String get phaseLastQuarter => 'Last quarter';

  @override
  String get phaseWaningCrescent => 'Waning crescent';

  @override
  String nextNewMoon(String when, String time) {
    return 'New moon $when, about $time';
  }

  @override
  String get daylight => 'Daylight';

  @override
  String daylightLine(String rise, String set, String length) {
    return 'Sunrise $rise, sunset $set: $length of daylight';
  }

  @override
  String daylightChange(String diff) {
    return '$diff shorter than a week ago';
  }

  @override
  String daylightLonger(String diff) {
    return '$diff longer than a week ago';
  }

  @override
  String get appName => 'Prayer times';

  @override
  String get welcomeLine =>
      'Prayer times with your masjid’s jamaat, a silent phone at the right moment, and a record of every prayer.';

  @override
  String get languageLabel => 'Language';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get finish => 'Finish';

  @override
  String get skip => 'Skip';

  @override
  String stepOf(String n, String total) {
    return 'Step $n of $total';
  }

  @override
  String get whereDoYouPray => 'Where do you pray?';

  @override
  String get whereNote =>
      'Times are worked out for this place. You can add more later.';

  @override
  String get useMyLocationNote => 'Keeps up when you travel';

  @override
  String get searchCityNote => 'Karachi, Lahore, London…';

  @override
  String chosenPlace(String place) {
    return 'Times for $place';
  }

  @override
  String get whichSchool => 'Which school do you follow?';

  @override
  String get whichSchoolNote =>
      'It sets when Asr starts, how long Maghrib lasts and each prayer’s best time. You can change single rules later.';

  @override
  String asrAt(String time) {
    return 'Asr $time';
  }

  @override
  String get notSureSchool =>
      'Not sure? Most masjids in Pakistan follow Hanafi. Ask your imam, or match your masjid’s Asr time.';

  @override
  String get whenIsJamaat => 'When is jamaat at your masjid?';

  @override
  String get whenIsJamaatNote =>
      'Alerts, reminders and the silent phone all follow jamaat. Fine-tune each prayer later.';

  @override
  String get presetSelf => 'Set each prayer myself';

  @override
  String get presetSelfNote =>
      'Starts with typical times: Fajr 60 min before sunrise, Dhuhr 1:30, Asr 15 min after it starts, Maghrib 5 min after sunset, Isha the same time all week. Jamaat times opens after setup to change any';

  @override
  String get presetHome => 'I pray at home';

  @override
  String get presetHomeNote => 'No jamaat; alerts at the start time';

  @override
  String get letAlertsArrive => 'Let alerts arrive on time';

  @override
  String get letAlertsNote =>
      'Each one is asked for separately. Skip any you don’t need.';

  @override
  String get whyNotifications => 'For prayer, jamaat and ending alerts';

  @override
  String get whyExact => 'So alerts fire to the minute';

  @override
  String get whyBattery => 'Stops Android pausing the app';

  @override
  String get whyDnd => 'Only for auto-silent at jamaat';

  @override
  String get timesShown => 'Times shown';

  @override
  String get timesShownIntro =>
      'The five prayers always show. Pick the extra times for Today, widgets and the watch.';

  @override
  String nTimes(String n) {
    return '$n times';
  }

  @override
  String get showJamaatColumn => 'Jamaat column';

  @override
  String get showJamaatColumnNote => 'Under each start time';

  @override
  String get showImsakNote => 'Stop eating before Fajr';

  @override
  String get showSunriseNote => 'When Fajr ends';

  @override
  String get showDuhaNote => 'Forenoon prayer';

  @override
  String get showMidnightNote => 'When Isha ends (Hanafi preferred time)';

  @override
  String get showQiyamNote => 'Last third of the night';

  @override
  String get showTomorrowFajr => 'Tomorrow’s Fajr';

  @override
  String get showTomorrowFajrNote => 'After Isha';

  @override
  String get showEndingTimes => 'Ending times';

  @override
  String get showEndingTimesNote =>
      'The Ends column with each prayer’s preferred time';

  @override
  String get languageNumbers => 'Names and numbers';

  @override
  String get languageNote =>
      'Today, widgets and the watch use these choices. The app itself stays in English.';

  @override
  String get digits => 'Digits';

  @override
  String get digitsWestern => 'Western';

  @override
  String get digitsUrdu => 'Urdu';

  @override
  String get clock => 'Clock';

  @override
  String get clock12 => '12-hour';

  @override
  String get clock24 => '24-hour';

  @override
  String get clockUrduNote =>
      'In Urdu, the 12-hour clock names the part of the day: صبح، دوپہر، سہ پہر، شام، رات.';

  @override
  String get exceptionsTitle => 'Exceptions, these win over the rules';

  @override
  String get addException => 'Add an exception';

  @override
  String exceptionLine(String prayer, String time) {
    return '$prayer $time';
  }

  @override
  String oneDay(String day) {
    return '$day only';
  }

  @override
  String get newException => 'New exception';

  @override
  String get prayerLabel => 'Prayer';

  @override
  String get fromDay => 'From';

  @override
  String get toDay => 'Until';

  @override
  String wholeRamadan(String year) {
    return 'All of Ramadan $year';
  }

  @override
  String get saveException => 'Save exception';

  @override
  String get removeException => 'Remove exception';

  @override
  String wJamaatAt(String time) {
    return 'Jamaat $time';
  }

  @override
  String wInMinAt(String minutes, String masjid) {
    return 'In $minutes at $masjid';
  }

  @override
  String wIn(String minutes) {
    return 'In $minutes';
  }

  @override
  String get wTheMasjid => 'the masjid';

  @override
  String wSilentFrom(String time) {
    return 'Silent $time';
  }

  @override
  String get wToJamaat => 'to jamaat';

  @override
  String wToStart(String prayer) {
    return 'to $prayer';
  }

  @override
  String get wLeft => 'left';

  @override
  String wOfFive(String n) {
    return '$n of 5';
  }

  @override
  String wMarkPrayed(String prayer) {
    return 'Mark $prayer prayed';
  }

  @override
  String get wAllMarked => 'All marked today';

  @override
  String wStarts(String time) {
    return 'Starts $time';
  }

  @override
  String get widgetsTitle => 'Widgets';

  @override
  String get widgetLook => 'Look';

  @override
  String get lookAsApp => 'As app';

  @override
  String get lookLight => 'Light';

  @override
  String get lookDark => 'Dark';

  @override
  String get lookClear => 'See-through';

  @override
  String get widgetHijri => 'Hijri date';

  @override
  String get widgetHijriNote => 'Dropped first when the widget is narrow';

  @override
  String get widgetsIntro =>
      'Five widgets: Next jamaat, Today, Countdown, Smart countdown and Tracker with a Mark prayed button. Add one here, or long-press the home screen, then Widgets. The home screen needs a free space for it.';

  @override
  String get addWidget => 'Add to home screen';

  @override
  String get widgetNext => 'Next jamaat';

  @override
  String get widgetToday => 'Today';

  @override
  String get widgetCountdown => 'Countdown';

  @override
  String get widgetTracker => 'Tracker';

  @override
  String get widgetNextNote =>
      '4 by 1: the next jamaat, minutes left and when the phone goes silent';

  @override
  String get widgetTodayNote =>
      '4 by 2: today’s five prayers with start and jamaat times';

  @override
  String get widgetCountdownNote => '2 by 2: minutes to the next jamaat';

  @override
  String get widgetTrackerNote =>
      '2 by 2: today’s marks and a Mark prayed button';

  @override
  String get pinNotSupported =>
      'This launcher can’t add widgets from the app. Long-press the home screen, then Widgets, then Prayer times.';

  @override
  String get groupWidgets => 'Widgets and watch';

  @override
  String get markLinkTitle => 'Mark from a link';

  @override
  String markLinkAsk(String prayer, String day, String status) {
    return 'Another app asked to mark $prayer, $day as $status.';
  }

  @override
  String get markLinkBad => 'This link isn’t a prayer this app knows.';

  @override
  String get save => 'Save';

  @override
  String get backupSync => 'Backup and sync';

  @override
  String get keepInDrive => 'Keep my record in Google Drive';

  @override
  String get keepInDriveOff =>
      'Off: your record is only on this phone, plus Android’s own backup. Turn on to restore it on a new phone and share it with your tablet.';

  @override
  String syncedAt(String when) {
    return 'Synced $when. Your record stays in your own Drive; we never see it.';
  }

  @override
  String get notSyncedYet =>
      'Not synced yet. Your record stays in your own Drive; we never see it.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncing => 'Syncing…';

  @override
  String get syncSignedOut => 'Google asks you to sign in again.';

  @override
  String get syncFailed =>
      'The last sync didn’t finish. It tries again on its own.';

  @override
  String get signInAgain => 'Sign in again';

  @override
  String get syncNotConfigured =>
      'Drive sync isn’t set up in this build yet: the app needs its Google sign-in client. Export and automation work.';

  @override
  String get sharingRecord => 'Sharing this record';

  @override
  String get thisPhone => 'This phone';

  @override
  String deviceSynced(String when) {
    return 'Synced $when';
  }

  @override
  String get restoreDay => 'Restore a day';

  @override
  String get restoreDayNote =>
      'Settings, jamaat rules and reminders as they were at the end of a day, from the last 30';

  @override
  String restoreConfirm(String day) {
    return 'Bring back your settings, jamaat rules and reminders as they were at the end of $day? Prayers you marked stay as they are. Your other devices switch at their next sync.';
  }

  @override
  String get restore => 'Restore';

  @override
  String restoredN(String n) {
    return '$n settings brought back';
  }

  @override
  String get noCopies =>
      'No daily copies yet. The first is made at the next sync.';

  @override
  String get exportCsv => 'Export as a spreadsheet';

  @override
  String get exportCsvNote => 'Every prayer and how you prayed it, as CSV';

  @override
  String get advanced => 'Advanced';

  @override
  String get automationTitle => 'Connect another app';

  @override
  String get automationNote =>
      'Lets apps you trust on this phone, like Tasker or Automate, add marks and hear about yours.';

  @override
  String get automationHooks => 'Automation';

  @override
  String get hookMark =>
      'Mark a prayer: broadcast app.prayertimes.MARK with key and status';

  @override
  String get hookMarked => 'A prayer was marked here: app.prayertimes.MARKED';

  @override
  String get hookTimes =>
      'Today’s times: send app.prayertimes.TIMES, get app.prayertimes.TIMES_RESULT';

  @override
  String get hookLink =>
      'Open a prayer to mark: prayertimes://mark?key=2026-10-09/asr&status=jamaat';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get yourRecord => 'Your record';

  @override
  String get watchPrayed => 'Prayed';

  @override
  String get watchHowDidYouPray => 'How did you pray';

  @override
  String get watchSwipeCancel => 'Swipe right to cancel';

  @override
  String get watchMarkMadeUp => 'Mark made up';

  @override
  String get watchSynced => 'Saved on the watch and phone';

  @override
  String get watchUndo => 'Undo';

  @override
  String get watchNext => 'Next';

  @override
  String watchAdhanAt(String time) {
    return 'adhan $time';
  }

  @override
  String watchSilentFrom(String time) {
    return 'Silent from $time';
  }

  @override
  String watchJamaatIn(String time, String minutes) {
    return 'Jamaat $time · $minutes';
  }

  @override
  String watchStartsIn(String time, String minutes) {
    return 'Starts $time · $minutes';
  }

  @override
  String watchWeekSummary(String jamaat, String owed) {
    return '$jamaat with jamaat, $owed to make up';
  }

  @override
  String get watchToday => 'Today’s times';

  @override
  String get watchThisWeek => 'This week';

  @override
  String get watchQibla => 'Qibla';

  @override
  String watchTurnLeft(String deg) {
    return 'Turn $deg° left';
  }

  @override
  String watchTurnRight(String deg) {
    return 'Turn $deg° right';
  }

  @override
  String get watchFacing => 'Facing the Qibla';

  @override
  String get watchNoPhone =>
      'Open Prayer times on your phone once to send the times to the watch.';

  @override
  String get watchNothingOwed => 'Nothing to make up';

  @override
  String get watchDayLetters => 'S,M,T,W,T,F,S';

  @override
  String get watchSavedHere =>
      'Saved on the watch; goes to the phone when they connect';

  @override
  String get remindersIntro =>
      'Your own reminders, timed from a prayer or its jamaat.';

  @override
  String get newReminder => 'New reminder';

  @override
  String get editReminder => 'Reminder';

  @override
  String get reminderTitle => 'Title';

  @override
  String get reminderTitleHint => 'Leave for the masjid';

  @override
  String get timedFrom => 'Timed from';

  @override
  String get prayerStart => 'Prayer start';

  @override
  String minBefore(String n) {
    return '$n min before';
  }

  @override
  String minAfter(String n) {
    return '$n min after';
  }

  @override
  String get atTheTime => 'At the time';

  @override
  String get repeat => 'Repeat';

  @override
  String get everyDay => 'every day';

  @override
  String get alertAs => 'Alert as';

  @override
  String get asNotification => 'Notification';

  @override
  String get asAlarm => 'Alarm';

  @override
  String firesTodayAt(String time) {
    return 'Today this fires at $time.';
  }

  @override
  String firesNextAt(String when) {
    return 'Next: $when.';
  }

  @override
  String get notToday => 'Not today';

  @override
  String get saveReminder => 'Save reminder';

  @override
  String get deleteReminder => 'Delete reminder';

  @override
  String reminderRule(String offset, String anchor, String days) {
    return '$offset $anchor · $days';
  }

  @override
  String anchorJamaat(String prayer) {
    return '$prayer jamaat';
  }

  @override
  String nextReminder(String when) {
    return 'Next: $when';
  }

  @override
  String get reminderOff => 'Off';

  @override
  String nextReminderFooter(String title, String time) {
    return '$title, $time';
  }

  @override
  String get channelReminders => 'Reminders';

  @override
  String get islamicDates => 'Islamic dates';

  @override
  String islamicSub(String from, String to, String source) {
    return '$from to $to, $source dates';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterFasts => 'Fasts';

  @override
  String get filterEids => 'Eids';

  @override
  String get filterNights => 'Nights';

  @override
  String get mondaysThursdays =>
      'Every Monday and Thursday, and the white days, the 13th to 15th of each month';

  @override
  String get tagFast => 'Fast';

  @override
  String get tagHoliday => 'Holiday';

  @override
  String get tagNight => 'Night';

  @override
  String get tagNoFasting => 'No fasting';

  @override
  String get tagHajj => 'Hajj';

  @override
  String monthBegins(String day) {
    return 'Begins $day';
  }

  @override
  String get evWhiteDays => 'White-day fasts';

  @override
  String get evMiraj => 'Isra and Mi’raj, Shab-e-Miraj';

  @override
  String get evBarat => 'Shab-e-Barat';

  @override
  String get evRamadan => 'Ramadan begins';

  @override
  String get evQadr => 'Laylat al-Qadr, the odd nights';

  @override
  String get evEidFitr => 'Eid al-Fitr';

  @override
  String get evShawwal => 'Six fasts of Shawwal';

  @override
  String get evFirstTen => 'First ten days of Dhul Hijjah';

  @override
  String get evHajj => 'Hajj';

  @override
  String get evArafah => 'Day of Arafah';

  @override
  String get evEidAdha => 'Eid al-Adha';

  @override
  String get evTashreeq => 'Days of Tashreeq';

  @override
  String get evNewYear => 'Islamic new year';

  @override
  String get evAshura => 'Ashura';

  @override
  String get evMilad => 'Eid Milad-un-Nabi';

  @override
  String theNightOf(String day) {
    return 'The night of $day';
  }

  @override
  String get islamicNote =>
      'Dates after the announced month are expected and confirmed when the Ruet-e-Hilal Committee announces each month. Hajj follows Saudi dates.';

  @override
  String get allDates => 'All Islamic dates';

  @override
  String nextWhiteDays(String range) {
    return 'White-day fasts $range';
  }

  @override
  String get calGregorian => 'Gregorian';

  @override
  String get calHijri => 'Hijri';

  @override
  String get showTimes => 'Show times';

  @override
  String get prevMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String chosenDay(String day, String hijri, String rel) {
    return '$day, $hijri, $rel';
  }

  @override
  String get todayWord => 'today';

  @override
  String get addToCalendar => 'Add to calendar';

  @override
  String get showInCalendar => 'Show prayers in my calendar';

  @override
  String get showInCalendarNote =>
      '14 days ahead, updated when times or rules change';

  @override
  String get whichCalendar => 'Which calendar';

  @override
  String get phoneOnlyCalendar => 'This phone only';

  @override
  String get phoneOnlyCalendarNote =>
      'A separate calendar the app creates on this phone. Nothing leaves the phone.';

  @override
  String get googleCalendarNote =>
      'Shows on the web and your other devices. Tip: make a calendar called Prayer in Google Calendar first.';

  @override
  String get eventCovers => 'Each event covers';

  @override
  String get coverSilent => 'Silent window';

  @override
  String get coverJamaat => 'Jamaat, 15 min';

  @override
  String get coverWhole => 'Whole prayer time';

  @override
  String get showAsBusy => 'Show as busy';

  @override
  String get showAsBusyNote => 'So meetings aren’t booked over jamaat';

  @override
  String get calendarNote =>
      'Only this phone adds the events, so your tablet won’t add them twice. Turning this off removes every event the app added and nothing else.';

  @override
  String get calendarDenied =>
      'Calendar access is off for this app. Allow it in Android settings.';

  @override
  String eventJamaat(String time) {
    return 'Jamaat $time';
  }

  @override
  String eventSilent(String from, String to) {
    return 'Silent $from to $to';
  }

  @override
  String yearSoFar(String year) {
    return '$year so far';
  }

  @override
  String yearShare(String pct) {
    return '$pct on time or with jamaat';
  }

  @override
  String get yearViewMonths => 'Months';

  @override
  String get yearViewDays => 'Every day';

  @override
  String get yearViewPrayers => 'Prayers';

  @override
  String withJamaatShare(String pct) {
    return '$pct with jamaat';
  }

  @override
  String monthStats(
    String month,
    String jamaat,
    String ontime,
    String late,
    String missed,
  ) {
    return '$month: $jamaat with jamaat, $ontime on time, $late late, $missed missed';
  }

  @override
  String get yearNote =>
      'The view you pick is remembered. Missed prayers you make up move to made up in Week and Month.';

  @override
  String get noDataYet => 'Nothing marked yet this year.';

  @override
  String get monthlyTimetable => 'Monthly timetable';

  @override
  String get monthlyTimetableNote =>
      'Start and jamaat times for every day of a month';

  @override
  String get startTimes => 'Start times';

  @override
  String get jamaatTimes2 => 'Jamaat times';

  @override
  String get timetableNote => 'Fridays show Jumu’ah in the Dhuhr column.';

  @override
  String get sharePdf => 'Share as PDF';

  @override
  String placeAndHijri(String place, String range) {
    return '$place, $range';
  }

  @override
  String get timetable => 'Timetable';

  @override
  String get followSystemDark => 'Follow system dark mode';

  @override
  String followSystemDarkNote(String light, String dark) {
    return '$light by day, $dark when the phone is in dark mode';
  }

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get themeNoteClassic => 'Green-teal header, the default';

  @override
  String get themeNoteWhite => 'Light, no coloured header';

  @override
  String get themeNoteDynamic => 'From your wallpaper; sample is moss';

  @override
  String get themeNoteNight => 'Dark slate, for evenings';

  @override
  String get themeNoteBlack => 'For OLED screens, never pure black';

  @override
  String get appearanceNote =>
      'Widgets use the same theme. The watch always uses Black.';

  @override
  String get hadAppBefore => 'Had the app before? Restore from Google Drive';

  @override
  String get restoringFromDrive => 'Restoring from Google Drive…';

  @override
  String get restoreFailed =>
      'Could not restore from Google Drive. Check your connection and try again.';

  @override
  String get restoredDone => 'Your record is back.';

  @override
  String get masjidTimetableTitle => 'Masjid timetable';

  @override
  String get importTimetable => 'Import timetable';

  @override
  String get importTimetableNote =>
      'A CSV with a date column and the five prayers, for example date, fajr, dhuhr, asr, maghrib, isha. Where it has a time it is used instead of the rules.';

  @override
  String timetableImported(String when, String from, String to, String n) {
    return 'Imported $when, covers $from to $to, $n days';
  }

  @override
  String get timetableRemove => 'Remove timetable';

  @override
  String timetableOk(String n) {
    return 'Timetable imported: $n days.';
  }

  @override
  String timetableSkipped(String n, String skipped) {
    return 'Timetable imported: $n days, $skipped rows skipped.';
  }

  @override
  String get timetableEmpty => 'That file is empty.';

  @override
  String get timetableNoDate => 'The first row needs a date column.';

  @override
  String get timetableNoPrayers =>
      'No prayer columns found. Name them fajr, dhuhr, asr, maghrib, isha.';

  @override
  String get timetableNoRows => 'No rows had a date and a time.';

  @override
  String get timetableWins =>
      'Where the masjid timetable has a time it is used instead of this rule.';

  @override
  String get presetTimetable => 'My masjid publishes a timetable';

  @override
  String get presetTimetableNote =>
      'Import a CSV; the app follows it and uses your rules for days it doesn’t cover';

  @override
  String get watchSettingsTitle => 'Watch';

  @override
  String get watchPrayedButton => 'The Prayed button';

  @override
  String get watchAskHow => 'Ask how I prayed';

  @override
  String get watchAskHowNote => 'With jamaat, on time or late. One more tap';

  @override
  String get watchOneTapTitle => 'One tap, decide by the time';

  @override
  String get watchOneTapNote =>
      'During the silent window it counts as jamaat; otherwise on time, or late once the late time has passed';

  @override
  String get watchSettingsNote =>
      'Playing the adhan on the watch and silencing it at jamaat are not offered: the phone does both.';

  @override
  String get watchAlertsTitle => 'Alerts on the watch';

  @override
  String get watchVibrateAdhan => 'Vibrate at the adhan';

  @override
  String get watchVibrateAdhanNote =>
      'Three long pulses. Off by default: the watch already mirrors the phone';

  @override
  String get watchTapBefore => 'Tap before jamaat';

  @override
  String get watchTapBeforeNote =>
      'One tap 10 min before, if the prayer is not marked';

  @override
  String get watchChange => 'Change';

  @override
  String watchJamaatInShort(String minutes) {
    return 'Jamaat in $minutes';
  }

  @override
  String watchStartsInShort(String minutes) {
    return 'Starts in $minutes';
  }

  @override
  String watchDayJamaat(String time) {
    return 'Jamaat $time';
  }

  @override
  String watchDayPreferred(String time) {
    return 'Preferred $time';
  }

  @override
  String watchDayStarts(String time) {
    return 'Starts $time';
  }

  @override
  String get namesArabic => 'Arabic';

  @override
  String get optDhuhrThird => 'First third of its time';

  @override
  String get optDhuhrHalf => 'First half of its time';

  @override
  String get optDhuhrHourBeforeAsr => 'Until an hour before Asr';

  @override
  String get adhanStyleTitle => 'Adhan style';

  @override
  String get adhanFull => 'Full adhan';

  @override
  String get adhanFullNote => 'The whole call to prayer; Fajr plays its own';

  @override
  String get adhanHayya => 'Hayya ala-salah, hayya ala-l-falah';

  @override
  String get adhanHayyaNote =>
      'Just the call “come to prayer, come to success”';

  @override
  String get adhanTakbeer => 'Takbeer only';

  @override
  String get adhanTakbeerNote => 'Just the opening Allahu Akbar';

  @override
  String get adhanStyleNote =>
      'The adhan that comes with the app (Fajr has its own). Choose a sound file below to use your own instead.';

  @override
  String get actionMadeUp => 'Made up';

  @override
  String liveStartsAt(String prayer, String time) {
    return '$prayer at $time';
  }

  @override
  String livePreferredUntil(String prayer, String time) {
    return '$prayer: preferred until $time';
  }

  @override
  String liveEnded(String prayer) {
    return '$prayer time has ended';
  }

  @override
  String get liveEndedText => 'Not marked. Mark it made up or missed.';

  @override
  String get liveTitle => 'Live notification';

  @override
  String get liveOnLabel => 'One live notification per prayer';

  @override
  String get liveStartBefore => 'Before the start';

  @override
  String get liveStartAfter => 'After the start and jamaat';

  @override
  String get liveJamaatBefore => 'Before jamaat';

  @override
  String get livePreferredBefore => 'Before the preferred time ends';

  @override
  String get liveEndBefore => 'Before the time ends';

  @override
  String get liveOnNote =>
      'One notification per prayer, live in the status bar from shortly before the start until the time ends, counting to the start, jamaat, the preferred end and the end. It replaces the Ending soon and Did you pray? notifications and goes once the prayer is marked.';

  @override
  String liveStartBeforeNote(String n) {
    return 'Appears $n min before the start and stays live until the time ends';
  }

  @override
  String liveStartAfterNote(String n) {
    return 'Stays live $n min after the start and after jamaat';
  }

  @override
  String liveJamaatBeforeNote(String n) {
    return '$n min before jamaat: the app colour';
  }

  @override
  String livePreferredBeforeNote(String n) {
    return 'Beeps $n min before the preferred time ends';
  }

  @override
  String liveEndBeforeNote(String n) {
    return '$n min before the time ends: red, with a beep';
  }

  @override
  String get aboutApp => 'About';

  @override
  String aboutVersion(String version) {
    return 'Prayer Times $version';
  }

  @override
  String get disclaimers => 'Disclaimers';

  @override
  String get disclaimerTimes =>
      'Prayer times are calculated from your location and the rules you choose. They are estimates and can differ by a few minutes from your masjid. When in doubt, follow your local masjid or scholars.';

  @override
  String get disclaimerJamaat =>
      'Jamaat times are the ones you enter or your masjid’s timetable. The app cannot confirm them.';

  @override
  String get disclaimerHijri =>
      'Hijri dates are calculated, or follow Pakistan’s announcements, and can be a day off until the moon is sighted.';

  @override
  String get disclaimerQibla =>
      'The Qibla direction relies on your phone’s compass. Keep the phone away from metal and magnets, and calibrate the compass if it drifts.';

  @override
  String get disclaimerLocation =>
      'Your location is used only to work out prayer times and the Qibla.';

  @override
  String get disclaimerRuling =>
      'This app helps you keep track of your prayers. It is not a religious ruling (fatwa).';

  @override
  String get credits => 'Credits';

  @override
  String get creditIcon =>
      'App icon: “Shah Faisal Masjid” illustration by kreatikar on Pixabay, used under the Pixabay Content License.';

  @override
  String get silentOn => 'Silenced';

  @override
  String get silentOffForPrayer => 'Not silenced';

  @override
  String silentTimingLine(String before, String after) {
    return '$before min before jamaat to $after min after';
  }

  @override
  String silentJumuahLine(String before, String after) {
    return '$before min before the khutbah to $after min after the last jamaat';
  }

  @override
  String silenceThisPrayer(String prayer) {
    return 'Silence the phone for $prayer';
  }

  @override
  String get silentOwnTiming => 'Its own timing';

  @override
  String silentUsesGeneral(String before, String after) {
    return 'Uses the general timing: $before min before, $after min after';
  }

  @override
  String get headerShowLess => 'Show less';

  @override
  String get headerShowMore => 'Show more';

  @override
  String toFajr(String duration) {
    return '$duration to Fajr';
  }

  @override
  String toSunrise(String duration) {
    return '$duration to sunrise';
  }

  @override
  String thisMonthsMoon(String month) {
    return 'This month’s moon · $month';
  }

  @override
  String get whiteDaysNote =>
      'Shaded: the white days, the 13th to 15th, when many fast.';

  @override
  String get kindCombined => 'After the earlier prayer’s jamaat';

  @override
  String kindCombinedNote(String prayer) {
    return 'Combined prayers: a set time after $prayer jamaat';
  }

  @override
  String ruleAfterJamaatOf(String minutes, String prayer) {
    return '$minutes min after $prayer jamaat';
  }

  @override
  String get optDhuhrShafiAsr => 'Until the one-shadow Asr (Hanafi)';

  @override
  String get optDhuhrAsrStart =>
      'Until Asr starts (Ja’fari, valid until sunset)';

  @override
  String get methodMwl => 'Muslim World League';

  @override
  String get methodEgyptian => 'Egyptian General Authority';

  @override
  String get methodUmmAlQura => 'Umm al-Qura, Makkah';

  @override
  String get methodDubai => 'Dubai';

  @override
  String get methodMoonsighting => 'Moonsighting Committee';

  @override
  String get methodIsna => 'ISNA, North America';

  @override
  String get methodKuwait => 'Kuwait';

  @override
  String get methodQatar => 'Qatar';

  @override
  String get methodSingapore => 'MUIS, Singapore';

  @override
  String get methodTehran => 'University of Tehran';

  @override
  String get methodTurkey => 'Diyanet, Turkey';

  @override
  String fajrAngle(String deg) {
    return 'Fajr $deg°';
  }

  @override
  String ishaAngle(String deg) {
    return 'Isha $deg°';
  }

  @override
  String ishaAfterSunset(String minutes) {
    return 'Isha $minutes min after sunset';
  }

  @override
  String get optDawnMethod => 'The calculation method’s angle';

  @override
  String streakDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Full-day streak: $n days',
      one: 'Full-day streak: 1 day',
    );
    return '$_temp0';
  }

  @override
  String streakShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String get streakNone =>
      'No full-day streak yet: pray all five today to start one';

  @override
  String get optDuskMethod => 'The calculation method’s angle';

  @override
  String get optDusk18 => 'Dusk at 18° (the white twilight is gone)';

  @override
  String get optDusk17 => 'Dusk at 17°';

  @override
  String get optDusk15 => 'Dusk at 15°';

  @override
  String get optIsha90 => '90 min after sunset';

  @override
  String phaseStartsIn(String duration) {
    return 'Starts in $duration';
  }

  @override
  String phasePreferredEndsIn(String duration) {
    return 'Pref. ends in $duration';
  }

  @override
  String phaseEndsIn(String duration) {
    return 'Ends in $duration';
  }

  @override
  String goToNextDay(String day) {
    return 'Next day: $day';
  }

  @override
  String liveNextTitle(String prayer, String time) {
    return 'Next: $prayer at $time';
  }

  @override
  String get wSmartStarts => 'Starts';

  @override
  String get wSmartJamaat => 'Jamaat';

  @override
  String get wSmartPreferred => 'Preferred ends';

  @override
  String get wSmartEnds => 'Ends';

  @override
  String wSmartAt(String time) {
    return 'at $time';
  }

  @override
  String get wStale => 'Open the app to update';

  @override
  String get widgetSmart => 'Smart countdown';

  @override
  String get widgetSmartNote =>
      '3 by 2: to the start, jamaat, preferred end and end';

  @override
  String get wPreferredShort => 'Preferred';

  @override
  String get wChipStart => 'Start';

  @override
  String get wChipJamaat => 'Jmt';

  @override
  String get wChipPreferred => 'Pref';

  @override
  String get wChipEnds => 'End';

  @override
  String wNextAt(String prayer, String time) {
    return 'Next: $prayer at $time';
  }

  @override
  String wPrayedCount(String n) {
    return '$n of 5 prayed today';
  }

  @override
  String wPrayerStarted(String prayer) {
    return '$prayer started';
  }

  @override
  String get azanWithoutJamaat => 'Azan at the start with no jamaat time';

  @override
  String get azanWithoutJamaatNote =>
      'A prayer with no jamaat time plays its azan when it starts. Off, it beeps instead.';

  @override
  String get tgtPref => 'Pref. ends';

  @override
  String get tgtSoon => 'Ending soon';

  @override
  String get wChipSoon => 'Soon';

  @override
  String get timeStart => 'Start';

  @override
  String get timeJamaat => 'Jamaat';

  @override
  String get timePref => 'Pref.';

  @override
  String get timeSoon => 'Soon';

  @override
  String get timeEnd => 'End';

  @override
  String phaseSoonIn(String duration) {
    return 'Ending soon in $duration';
  }

  @override
  String get kindExpression => 'Formula';

  @override
  String get kindExpressionNote =>
      'Your own formula, for example ceil(start, 15) + 15';

  @override
  String get exprFormula => 'Formula';

  @override
  String get exprHint => 'ceil(start, 15) + 15';

  @override
  String get exprNoTime => 'This formula gives no time today';

  @override
  String get fdTitle => 'Formula guide';

  @override
  String get fdIntro =>
      'A formula works out the jamaat time. Times are minutes after midnight, so 13:30 is 810; write at(13, 30) to type a clock time. The next 14 days update as you type.';

  @override
  String get fdNames => 'Names';

  @override
  String get fdStart => 'This prayer\'s start';

  @override
  String get fdEnd => 'This prayer\'s end';

  @override
  String get fdPreferredEnd =>
      'Its preferred end (the end itself where the school has none)';

  @override
  String get fdSun => 'Sunrise, sunset and midnight';

  @override
  String get fdLatestStart =>
      'This prayer\'s latest start this week (for weekly rules)';

  @override
  String get fdWeekday => 'Day of the week, Monday 1 to Sunday 7';

  @override
  String get fdFriday => '1 on Friday, otherwise 0';

  @override
  String get fdDate => 'Day of the month and month number';

  @override
  String get fdPrayerTimes =>
      'Each prayer\'s start and end, for example asr_start, isha_end';

  @override
  String get fdJamaats =>
      'An earlier prayer\'s jamaat: fajr_jamaat, dhuhr_jamaat, asr_jamaat, maghrib_jamaat';

  @override
  String get fdFunctions => 'Functions';

  @override
  String get fdRound =>
      'Round up, down or to the nearest multiple of step (1 if left out)';

  @override
  String get fdMinMax =>
      'The smallest, the largest, the size of x, and x kept between low and high';

  @override
  String get fdAt => 'A clock time as minutes: at(13, 30) is 810';

  @override
  String get fdOperators => 'Operators';

  @override
  String get fdMath =>
      'Add, subtract, multiply, divide; // divides and rounds down; % is the remainder; ** is the power';

  @override
  String get fdCompare => 'Compare, and combine conditions';

  @override
  String get fdIf => 'One value or another, as in Python';

  @override
  String get fdExamples => 'Examples (tap one to use it)';

  @override
  String get fdEx1 => 'Round the start up to 15 minutes, then add 15';

  @override
  String get fdEx2 => 'An hour before the end, rounded down to 5 (Fajr)';

  @override
  String get fdEx3 => 'Isha 10 minutes after Maghrib\'s jamaat';

  @override
  String get fdEx4 => 'A fixed time on Fridays, a rounded one on other days';

  @override
  String get fdEx5 =>
      'Weekly: the week\'s latest start rounded down to 5, plus 10';

  @override
  String get fdNote =>
      'The limits (never before, never after, at least N min after the adhan) still apply to the result. A formula that fails gives no jamaat time and the editor says why.';

  @override
  String get hapticsTitle => 'Haptics';

  @override
  String get hapticsNote =>
      'A short vibration when you tap, switch or mark a prayer. Android\'s own touch feedback setting still applies.';

  @override
  String get alertLogTitle => 'Alert log';

  @override
  String get alertLogLink => 'Alert log';

  @override
  String get alertLogIntro =>
      'For when an alert did not arrive: what is planned next, and what happened to each one that fired.';

  @override
  String get alertLogComing => 'Coming up';

  @override
  String get alertLogRecent => 'Recently';

  @override
  String get alertLogNothing => 'Nothing yet';

  @override
  String get alertLogRefresh => 'Refresh';

  @override
  String hijriMonthBeganAsk(String month) {
    return 'When did $month begin?';
  }

  @override
  String hijriTodayIs(String date) {
    return 'Today is $date';
  }

  @override
  String hijriTodayWouldBe(String date) {
    return 'Today would be $date';
  }

  @override
  String get hijriConfirmNote =>
      'The committee\'s announcement for this month isn\'t in the app yet. If you\'ve checked it, confirm the day and the date stops saying expected.';

  @override
  String hijriConfirmDay(String date) {
    return 'Confirm $date';
  }

  @override
  String hijriBegan(String date) {
    return 'Began $date';
  }

  @override
  String get hijriConfirmedByYou => 'Confirmed by you';

  @override
  String get hijriChange => 'Change';

  @override
  String hijriNextExpected(String month) {
    return '$month will say expected again from its 1st until you confirm it or the committee\'s date reaches the app.';
  }

  @override
  String skyNow(String time) {
    return 'Now $time';
  }

  @override
  String skyBackToNow(String time) {
    return 'Back to now, $time';
  }

  @override
  String moonLit(String percent) {
    return 'Moon $percent% lit';
  }

  @override
  String get duhaShort => 'Duha';

  @override
  String alertSilentNoAccess(String prayer) {
    return 'Couldn\'t silence the phone for $prayer';
  }

  @override
  String get alertSilentNoAccessText =>
      'Auto-silent needs Do Not Disturb access. Tap to allow it.';

  @override
  String get silentNeedsAccessShort => 'Needs access';

  @override
  String get silentNeedsAccessAria =>
      'Auto-silent can\'t silence the phone: Do Not Disturb access is off. Allow it in Auto-silent';

  @override
  String get hijriOnline => 'Confirm online';

  @override
  String get hijriOnlineNote =>
      'Reads the date from Daily Jang\'s website, or from a public list of the committee\'s announcements when Jang can\'t be read. If neither works, the date says expected.';

  @override
  String get hijriOnlineChecking => 'Checking…';

  @override
  String get hijriOnlineCheckNow => 'Check now';

  @override
  String get hijriOnlineNotYet => 'Not checked yet';

  @override
  String hijriOnlineFromJang(String time) {
    return 'Checked $time: Daily Jang';
  }

  @override
  String hijriOnlineFromList(String time) {
    return 'Checked $time: the backup list';
  }

  @override
  String hijriOnlineFailed(String time) {
    return 'Checked $time: couldn\'t read Jang or the backup list';
  }

  @override
  String get hijriFromJang => 'From Daily Jang';

  @override
  String get hijriFromList => 'From the pakistan-hijri list';

  @override
  String get watchTimeHasEnded => 'Time has ended';

  @override
  String get groupUpdates => 'Updates';

  @override
  String get updateWhatsNew => 'What’s new';

  @override
  String get updateCheck => 'Check for new versions';

  @override
  String get updateCheckNote =>
      'Asks GitHub once a day while the app is open. GitHub sees your phone’s internet address, nothing else.';

  @override
  String get updateCheckNow => 'Check now';

  @override
  String get updateChecking => 'Checking…';

  @override
  String updateUpToDate(String time) {
    return 'Up to date, checked $time';
  }

  @override
  String updateCheckFailed(String time) {
    return 'Couldn’t reach GitHub at $time';
  }

  @override
  String get updateNotChecked => 'Not checked yet';

  @override
  String get navMoreUpdate => 'More, a new version is out';

  @override
  String watchUpdateIsOut(String version) {
    return 'Version $version is out';
  }

  @override
  String get watchUpdateNote => 'Send it from your phone';

  @override
  String watchUpdateReady(String version) {
    return 'Version $version ready · Tap to install';
  }

  @override
  String get watchUpdateNotAllowed =>
      'Allow installs once with adb (see the app’s README)';

  @override
  String get watchUpdateInstalling => 'Installing… confirm on the next screen';

  @override
  String get updateSending => 'Sending to the watch…';

  @override
  String get updateNoWatch =>
      'No watch connected. Check Bluetooth and try again';

  @override
  String get updateDownloadFailed =>
      'Couldn’t download the watch app. Try again';

  @override
  String get updateSendFailed => 'Couldn’t send it to the watch. Try again';

  @override
  String aboutWatchVersion(String version) {
    return 'watch app $version';
  }

  @override
  String get updateBoth => 'Update phone and watch';

  @override
  String get updatePhone => 'Update the phone app';

  @override
  String get updateWatch => 'Update the watch app';

  @override
  String get updatePhoneInstalling =>
      'Installing… Android may ask you to confirm';

  @override
  String get updateNeedsPermission =>
      'Allow Prayer times to install apps, then tap again';

  @override
  String get updatePhoneFailed => 'Couldn’t update the phone app. Try again';

  @override
  String get updateWatchSent =>
      'Sent. The watch installs it, or asks you to tap its notification';

  @override
  String updateBanner(String version, String action) {
    return '$action to $version';
  }

  @override
  String get updateBrowserFallback =>
      'Couldn’t update in the app. Tap to download it in the browser';

  @override
  String get updateWrongSigner =>
      'This download isn’t signed like the installed app, so it wasn’t installed';

  @override
  String updateDownloadingPct(String percent) {
    return 'Downloading $percent%';
  }

  @override
  String updateSendingPct(String percent) {
    return 'Sending to the watch $percent%';
  }

  @override
  String get updateWaitingWatch => 'Waiting for the watch to check it…';

  @override
  String get updateReadyOnWatch =>
      'Ready on the watch. It installs it, or asks with a notification';

  @override
  String get updateWatchCurrent => 'The watch already has this version';

  @override
  String get statusListTitle => 'Prayers';

  @override
  String get statusNoteJamaat => 'Prayed with jamaat.';

  @override
  String get statusNoteOnTime => 'Prayed on your own, in time.';

  @override
  String get statusNoteLate =>
      'Prayed after its preferred time, still within its time.';

  @override
  String get statusNoteMissed =>
      'Not prayed and not made up yet. Tap Made up when you have prayed it.';

  @override
  String get statusNoteMadeUp => 'Missed, then prayed later (qaza).';

  @override
  String get rangeLast7 => 'Last 7 days';

  @override
  String get rangeHijriMonth => 'This Hijri month';

  @override
  String get rangeLast30 => 'Last 30 days';

  @override
  String get rangeLast3Months => 'Last 3 months';

  @override
  String get rangeAllDates => 'All dates';

  @override
  String get rangeCustom => 'Custom';

  @override
  String get rangeCustomSub => 'Pick the first and last day';

  @override
  String rangeFromDate(String date) {
    return 'From $date';
  }

  @override
  String rangeSinceStarted(String date) {
    return 'Since you started marking, $date';
  }

  @override
  String get dateRangeTitle => 'Date range';

  @override
  String get allPrayers => 'All prayers';

  @override
  String get prayersTitle => 'Prayers';

  @override
  String get prayersAll => 'All';

  @override
  String prayersShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count prayers',
      one: 'Show 1 prayer',
    );
    return '$_temp0';
  }

  @override
  String get sortTitle => 'Sort';

  @override
  String get sortNewest => 'Newest first';

  @override
  String get sortOldest => 'Oldest first';

  @override
  String get groupTitle => 'Group by';

  @override
  String get groupDate => 'By date';

  @override
  String get groupPrayer => 'By prayer';

  @override
  String get listEmptyTitle => 'Nothing here';

  @override
  String get listEmptyBody =>
      'No prayers with this status in this range. Open All dates to look further back.';

  @override
  String listMoreBefore(int count, String date) {
    return '$count more before $date';
  }

  @override
  String madeUpDone(String prayer, String day) {
    return '$prayer, $day marked made up';
  }

  @override
  String get undoAction => 'Undo';

  @override
  String statusCount(int count, String status) {
    return '$count $status';
  }

  @override
  String endedAt(String time) {
    return 'ended $time';
  }

  @override
  String get missedBadgeTitle => 'Missed badge';

  @override
  String get missedBadgeNote =>
      'How far back the Calendar tab, the watch and the list count prayers to make up.';

  @override
  String get missedBadgeOff => 'Off';
}
