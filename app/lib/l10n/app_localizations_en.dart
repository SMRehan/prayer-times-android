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
  String get actionSnooze => 'Snooze 5 min';

  @override
  String get actionSkipSilence => 'Skip silence today';

  @override
  String get actionWithJamaat => 'With jamaat';

  @override
  String get actionOnTime => 'On time';

  @override
  String get actionNotYet => 'Not yet';

  @override
  String get actionPrayed => 'Prayed';

  @override
  String get actionPrayedLate => 'Prayed late';

  @override
  String get actionStop => 'Stop adhan';

  @override
  String get actionAlreadyPrayed => 'Already prayed';

  @override
  String get actionQibla => 'Qibla';

  @override
  String get actionOpenToday => 'Open Today';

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
}
