import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  /// No description provided for @navLabel.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get navLabel;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabQibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get tabQibla;

  /// No description provided for @tabCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get tabCalendar;

  /// No description provided for @tabReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get tabReminders;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @calendarOwed.
  ///
  /// In en, this message translates to:
  /// **'Calendar, {count, plural, =1{1 prayer} other{{count} prayers}} to make up'**
  String calendarOwed(int count);

  /// No description provided for @currentPrayer.
  ///
  /// In en, this message translates to:
  /// **'Current prayer'**
  String get currentPrayer;

  /// No description provided for @nextPrayer.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get nextPrayer;

  /// No description provided for @todaysTimes.
  ///
  /// In en, this message translates to:
  /// **'Today\'s times'**
  String get todaysTimes;

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started {time}'**
  String started(String time);

  /// No description provided for @starts.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String starts(String time);

  /// No description provided for @jamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get jamaat;

  /// No description provided for @jamaatIn.
  ///
  /// In en, this message translates to:
  /// **'Jamaat in {duration}'**
  String jamaatIn(String duration);

  /// No description provided for @jamaatNow.
  ///
  /// In en, this message translates to:
  /// **'Jamaat now'**
  String get jamaatNow;

  /// No description provided for @jamaatWas.
  ///
  /// In en, this message translates to:
  /// **'Jamaat was {time}'**
  String jamaatWas(String time);

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String minutes(int m);

  /// No description provided for @hoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String hoursMinutes(int h, int m);

  /// No description provided for @adhanOn.
  ///
  /// In en, this message translates to:
  /// **'Adhan on'**
  String get adhanOn;

  /// No description provided for @adhanOff.
  ///
  /// In en, this message translates to:
  /// **'Adhan off'**
  String get adhanOff;

  /// No description provided for @adhanOnShort.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get adhanOnShort;

  /// No description provided for @adhanOffShort.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get adhanOffShort;

  /// No description provided for @adhanOnAria.
  ///
  /// In en, this message translates to:
  /// **'Adhan is on. Change in Notifications'**
  String get adhanOnAria;

  /// No description provided for @adhanOffAria.
  ///
  /// In en, this message translates to:
  /// **'Adhan is off. Change in Notifications'**
  String get adhanOffAria;

  /// No description provided for @silentWindow.
  ///
  /// In en, this message translates to:
  /// **'Silent {from} to {to}'**
  String silentWindow(String from, String to);

  /// No description provided for @silentWindowShort.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String silentWindowShort(String from, String to);

  /// No description provided for @silentOff.
  ///
  /// In en, this message translates to:
  /// **'Silent off'**
  String get silentOff;

  /// No description provided for @silentOnAria.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent is on, {from} to {to}. Change in Auto-silent'**
  String silentOnAria(String from, String to);

  /// No description provided for @silentOffAria.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent is off. Change in Auto-silent'**
  String get silentOffAria;

  /// No description provided for @markPrayed.
  ///
  /// In en, this message translates to:
  /// **'Mark {prayer} prayed'**
  String markPrayed(String prayer);

  /// No description provided for @markedJamaat.
  ///
  /// In en, this message translates to:
  /// **'{prayer} with jamaat. 27 times the reward'**
  String markedJamaat(String prayer);

  /// No description provided for @markedOnTime.
  ///
  /// In en, this message translates to:
  /// **'{prayer} prayed on time'**
  String markedOnTime(String prayer);

  /// No description provided for @markedLate.
  ///
  /// In en, this message translates to:
  /// **'{prayer} marked late'**
  String markedLate(String prayer);

  /// No description provided for @undoMark.
  ///
  /// In en, this message translates to:
  /// **'Undo {prayer}'**
  String undoMark(String prayer);

  /// No description provided for @colPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get colPrayer;

  /// No description provided for @colStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get colStart;

  /// No description provided for @colJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get colJamaat;

  /// No description provided for @colEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get colEnds;

  /// No description provided for @colPreferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred'**
  String get colPreferred;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @preferredUntil.
  ///
  /// In en, this message translates to:
  /// **'Preferred until'**
  String get preferredUntil;

  /// No description provided for @onTimeUntil.
  ///
  /// In en, this message translates to:
  /// **'On time until'**
  String get onTimeUntil;

  /// No description provided for @ends.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get ends;

  /// No description provided for @endsAt.
  ///
  /// In en, this message translates to:
  /// **'Ends {time}'**
  String endsAt(String time);

  /// No description provided for @preferredUntilAt.
  ///
  /// In en, this message translates to:
  /// **'Preferred until {time}'**
  String preferredUntilAt(String time);

  /// No description provided for @jamaatAt.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {time}'**
  String jamaatAt(String time);

  /// No description provided for @dislikedEndsIn.
  ///
  /// In en, this message translates to:
  /// **'Disliked · ends in {duration}'**
  String dislikedEndsIn(String duration);

  /// No description provided for @endingSoon.
  ///
  /// In en, this message translates to:
  /// **'Ending soon · {duration} left'**
  String endingSoon(String duration);

  /// No description provided for @phaseAria.
  ///
  /// In en, this message translates to:
  /// **'{prayer} is preferred until {pref}, then disliked, and ends at {end}'**
  String phaseAria(String prayer, String pref, String end);

  /// No description provided for @phaseAriaNoPref.
  ///
  /// In en, this message translates to:
  /// **'{prayer} ends at {end}'**
  String phaseAriaNoPref(String prayer, String end);

  /// No description provided for @toSunset.
  ///
  /// In en, this message translates to:
  /// **'{duration} to sunset'**
  String toSunset(String duration);

  /// No description provided for @sunsetNow.
  ///
  /// In en, this message translates to:
  /// **'Sunset now'**
  String get sunsetNow;

  /// No description provided for @afterSunset.
  ///
  /// In en, this message translates to:
  /// **'After sunset'**
  String get afterSunset;

  /// No description provided for @sunAndMoon.
  ///
  /// In en, this message translates to:
  /// **'Sun and moon'**
  String get sunAndMoon;

  /// No description provided for @prevDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get prevDay;

  /// No description provided for @nextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDay;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get pickDate;

  /// No description provided for @backToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get backToday;

  /// No description provided for @inDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{tomorrow} other{in {n} days}}'**
  String inDays(int n);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{yesterday} other{{n} days ago}}'**
  String daysAgo(int n);

  /// No description provided for @expected.
  ///
  /// In en, this message translates to:
  /// **'{date}, expected'**
  String expected(String date);

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet'**
  String get noReminders;

  /// No description provided for @allReminders.
  ///
  /// In en, this message translates to:
  /// **'All reminders'**
  String get allReminders;

  /// No description provided for @chooseCity.
  ///
  /// In en, this message translates to:
  /// **'{city}. Change location'**
  String chooseCity(String city);

  /// No description provided for @comingIn.
  ///
  /// In en, this message translates to:
  /// **'Coming in milestone {n}'**
  String comingIn(int n);

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @prayerTimeRules.
  ///
  /// In en, this message translates to:
  /// **'Prayer time rules'**
  String get prayerTimeRules;

  /// No description provided for @school.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get school;

  /// No description provided for @prayerNames.
  ///
  /// In en, this message translates to:
  /// **'Prayer names'**
  String get prayerNames;

  /// No description provided for @namesUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get namesUrdu;

  /// No description provided for @namesEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get namesEnglish;

  /// No description provided for @interface.
  ///
  /// In en, this message translates to:
  /// **'Interface language'**
  String get interface;

  /// No description provided for @themeClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get themeClassic;

  /// No description provided for @themeWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get themeWhite;

  /// No description provided for @themeDynamic.
  ///
  /// In en, this message translates to:
  /// **'Dynamic'**
  String get themeDynamic;

  /// No description provided for @themeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get themeNight;

  /// No description provided for @themeBlack.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get themeBlack;

  /// No description provided for @schoolHanafi.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get schoolHanafi;

  /// No description provided for @schoolShafii.
  ///
  /// In en, this message translates to:
  /// **'Shafi\'i'**
  String get schoolShafii;

  /// No description provided for @schoolMaliki.
  ///
  /// In en, this message translates to:
  /// **'Maliki'**
  String get schoolMaliki;

  /// No description provided for @schoolHanbali.
  ///
  /// In en, this message translates to:
  /// **'Hanbali'**
  String get schoolHanbali;

  /// No description provided for @schoolJafari.
  ///
  /// In en, this message translates to:
  /// **'Ja\'fari (Shia)'**
  String get schoolJafari;

  /// No description provided for @qiblaEmpty.
  ///
  /// In en, this message translates to:
  /// **'The compass comes in milestone 5. Qibla from {city}: {bearing}° from north.'**
  String qiblaEmpty(String city, String bearing);

  /// No description provided for @calendarEmpty.
  ///
  /// In en, this message translates to:
  /// **'Mark a prayer on Today and it shows here.'**
  String get calendarEmpty;

  /// No description provided for @remindersEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder timed from a prayer, like leaving 10 minutes before jamaat.'**
  String get remindersEmpty;

  /// No description provided for @alertTimeFor.
  ///
  /// In en, this message translates to:
  /// **'Time for {prayer}'**
  String alertTimeFor(Object prayer);

  /// No description provided for @alertStartedAt.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, {time}'**
  String alertStartedAt(Object prayer, Object time);

  /// No description provided for @alertJamaatAtIn.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {time} · in {duration}'**
  String alertJamaatAtIn(Object time, Object duration);

  /// No description provided for @alertHeadsUpTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} jamaat in {duration}'**
  String alertHeadsUpTitle(Object prayer, Object duration);

  /// No description provided for @alertHeadsUpText.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {jamaat}. Phone goes silent {from} to {to}; starred contacts still ring.'**
  String alertHeadsUpText(Object jamaat, Object from, Object to);

  /// No description provided for @alertHeadsUpTextNoSilent.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {jamaat}.'**
  String alertHeadsUpTextNoSilent(Object jamaat);

  /// No description provided for @alertKhutbahTitle.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah khutbah in {duration}'**
  String alertKhutbahTitle(Object duration);

  /// No description provided for @alertKhutbahText.
  ///
  /// In en, this message translates to:
  /// **'Khutbah {khutbah}, jamaat {jamaat}.'**
  String alertKhutbahText(Object khutbah, Object jamaat);

  /// No description provided for @alertSilentFor.
  ///
  /// In en, this message translates to:
  /// **'Silent for {prayer} jamaat, {from} to {to}'**
  String alertSilentFor(Object prayer, Object from, Object to);

  /// No description provided for @alertDidYouPray.
  ///
  /// In en, this message translates to:
  /// **'Did you pray {prayer}?'**
  String alertDidYouPray(Object prayer);

  /// No description provided for @alertDidYouPrayText.
  ///
  /// In en, this message translates to:
  /// **'Sound is back on. Preferred until {preferred}; {prayer} ends at {end}.'**
  String alertDidYouPrayText(Object preferred, Object prayer, Object end);

  /// No description provided for @alertDidYouPrayTextNoPref.
  ///
  /// In en, this message translates to:
  /// **'Sound is back on. {prayer} ends at {end}.'**
  String alertDidYouPrayTextNoPref(Object prayer, Object end);

  /// No description provided for @alertEndingSoon.
  ///
  /// In en, this message translates to:
  /// **'{prayer} ending soon'**
  String alertEndingSoon(Object prayer);

  /// No description provided for @alertEndingSoonText.
  ///
  /// In en, this message translates to:
  /// **'Not marked yet. Counts as late after {time}.'**
  String alertEndingSoonText(Object time);

  /// No description provided for @barJamaatTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} jamaat {time}'**
  String barJamaatTitle(Object prayer, Object time);

  /// No description provided for @barJamaatText.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {jamaat}. Silent {from} to {to}.'**
  String barJamaatText(Object jamaat, Object from, Object to);

  /// No description provided for @barNowTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} now'**
  String barNowTitle(Object prayer);

  /// No description provided for @barNowText.
  ///
  /// In en, this message translates to:
  /// **'Preferred until {preferred}. Ends {end}.'**
  String barNowText(Object preferred, Object end);

  /// No description provided for @barNowTextNoPref.
  ///
  /// In en, this message translates to:
  /// **'Ends {end}.'**
  String barNowTextNoPref(Object end);

  /// No description provided for @barDisliked.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, preferred time over'**
  String barDisliked(Object prayer);

  /// No description provided for @barNotMarkedEnds.
  ///
  /// In en, this message translates to:
  /// **'Not marked yet. {prayer} ends at {end}.'**
  String barNotMarkedEnds(Object prayer, Object end);

  /// No description provided for @barNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer} {time}'**
  String barNext(Object prayer, Object time);

  /// No description provided for @barMarked.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: {status}. Jamaat {jamaat}.'**
  String barMarked(Object prayer, Object status, Object jamaat);

  /// No description provided for @barMarkedNoJamaat.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: {status}.'**
  String barMarkedNoJamaat(Object prayer, Object status);

  /// No description provided for @chipToJamaat.
  ///
  /// In en, this message translates to:
  /// **'to jamaat'**
  String get chipToJamaat;

  /// No description provided for @chipEnds.
  ///
  /// In en, this message translates to:
  /// **'{prayer} ends'**
  String chipEnds(Object prayer);

  /// No description provided for @chipTo.
  ///
  /// In en, this message translates to:
  /// **'to {prayer}'**
  String chipTo(Object prayer);

  /// No description provided for @adhanPlaying.
  ///
  /// In en, this message translates to:
  /// **'Adhan playing'**
  String get adhanPlaying;

  /// No description provided for @flipHint.
  ///
  /// In en, this message translates to:
  /// **'Or turn the phone face down to stop'**
  String get flipHint;

  /// No description provided for @actionSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get actionSnooze;

  /// No description provided for @actionSkipSilence.
  ///
  /// In en, this message translates to:
  /// **'No silence'**
  String get actionSkipSilence;

  /// No description provided for @actionWithJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get actionWithJamaat;

  /// No description provided for @actionOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get actionOnTime;

  /// No description provided for @actionNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get actionNotYet;

  /// No description provided for @actionPrayed.
  ///
  /// In en, this message translates to:
  /// **'Prayed'**
  String get actionPrayed;

  /// No description provided for @actionPrayedLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get actionPrayedLate;

  /// No description provided for @actionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get actionStop;

  /// No description provided for @actionAlreadyPrayed.
  ///
  /// In en, this message translates to:
  /// **'Prayed'**
  String get actionAlreadyPrayed;

  /// No description provided for @actionQibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get actionQibla;

  /// No description provided for @actionOpenToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get actionOpenToday;

  /// No description provided for @statusJamaat.
  ///
  /// In en, this message translates to:
  /// **'With jamaat'**
  String get statusJamaat;

  /// No description provided for @statusOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get statusOnTime;

  /// No description provided for @statusLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get statusLate;

  /// No description provided for @statusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get statusMissed;

  /// No description provided for @statusMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Made up (qaza)'**
  String get statusMadeUp;

  /// No description provided for @channelAdhan.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get channelAdhan;

  /// No description provided for @channelHeadsUp.
  ///
  /// In en, this message translates to:
  /// **'Jamaat heads-up'**
  String get channelHeadsUp;

  /// No description provided for @channelPrompts.
  ///
  /// In en, this message translates to:
  /// **'Did you pray and ending soon'**
  String get channelPrompts;

  /// No description provided for @channelBar.
  ///
  /// In en, this message translates to:
  /// **'Prayer notification'**
  String get channelBar;

  /// No description provided for @channelSilent.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent'**
  String get channelSilent;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @autoSilent.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent'**
  String get autoSilent;

  /// No description provided for @adhanAndAlerts.
  ///
  /// In en, this message translates to:
  /// **'Adhan and alerts'**
  String get adhanAndAlerts;

  /// No description provided for @adhanAndAlertsNote.
  ///
  /// In en, this message translates to:
  /// **'At each prayer\'s start, and before jamaat'**
  String get adhanAndAlertsNote;

  /// No description provided for @eachPrayer.
  ///
  /// In en, this message translates to:
  /// **'Each prayer'**
  String get eachPrayer;

  /// No description provided for @typeAdhan.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get typeAdhan;

  /// No description provided for @typeBeep.
  ///
  /// In en, this message translates to:
  /// **'Beep'**
  String get typeBeep;

  /// No description provided for @typeVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get typeVibrate;

  /// No description provided for @typeSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get typeSilent;

  /// No description provided for @phoneAlarmSound.
  ///
  /// In en, this message translates to:
  /// **'Built-in adhan'**
  String get phoneAlarmSound;

  /// No description provided for @headsUpBefore.
  ///
  /// In en, this message translates to:
  /// **'Heads-up {n} min before jamaat'**
  String headsUpBefore(String n);

  /// No description provided for @headsUpBeforeKhutbah.
  ///
  /// In en, this message translates to:
  /// **'Heads-up {n} min before khutbah'**
  String headsUpBeforeKhutbah(String n);

  /// No description provided for @headsUpNone.
  ///
  /// In en, this message translates to:
  /// **'No heads-up'**
  String get headsUpNone;

  /// No description provided for @playAs.
  ///
  /// In en, this message translates to:
  /// **'Play the adhan and alerts as'**
  String get playAs;

  /// No description provided for @streamAlarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get streamAlarm;

  /// No description provided for @streamAlarmVolume.
  ///
  /// In en, this message translates to:
  /// **'Alarm volume'**
  String get streamAlarmVolume;

  /// No description provided for @streamAlarmNote.
  ///
  /// In en, this message translates to:
  /// **'Sounds even when the phone is on silent or vibrate, like an alarm clock. Swipe or turn the phone over to stop.'**
  String get streamAlarmNote;

  /// No description provided for @streamNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get streamNotification;

  /// No description provided for @streamNotificationVolume.
  ///
  /// In en, this message translates to:
  /// **'Notification volume'**
  String get streamNotificationVolume;

  /// No description provided for @streamNotificationNote.
  ///
  /// In en, this message translates to:
  /// **'Follows your ringer: quiet when the phone is on silent or vibrate, like a message.'**
  String get streamNotificationNote;

  /// No description provided for @streamMedia.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get streamMedia;

  /// No description provided for @streamMediaVolume.
  ///
  /// In en, this message translates to:
  /// **'Media volume'**
  String get streamMediaVolume;

  /// No description provided for @streamMediaNote.
  ///
  /// In en, this message translates to:
  /// **'Plays like music: through headphones, Bluetooth or the car, and pauses what you are listening to.'**
  String get streamMediaNote;

  /// No description provided for @fajrAsAlarm.
  ///
  /// In en, this message translates to:
  /// **'Fajr always as an alarm'**
  String get fajrAsAlarm;

  /// No description provided for @fajrAsAlarmNote.
  ///
  /// In en, this message translates to:
  /// **'So it can wake you whatever you pick above'**
  String get fajrAsAlarmNote;

  /// No description provided for @fullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full-screen at prayer time'**
  String get fullScreen;

  /// No description provided for @fullScreenNote.
  ///
  /// In en, this message translates to:
  /// **'Over the lock screen, like an alarm'**
  String get fullScreenNote;

  /// No description provided for @endingSoonToggle.
  ///
  /// In en, this message translates to:
  /// **'Ending soon'**
  String get endingSoonToggle;

  /// No description provided for @endingSoonNote.
  ///
  /// In en, this message translates to:
  /// **'Before a prayer counts as late, if not marked'**
  String get endingSoonNote;

  /// No description provided for @flipToStop.
  ///
  /// In en, this message translates to:
  /// **'Turn over to stop the adhan'**
  String get flipToStop;

  /// No description provided for @flipToStopNote.
  ///
  /// In en, this message translates to:
  /// **'Place the phone face down'**
  String get flipToStopNote;

  /// No description provided for @keepNotification.
  ///
  /// In en, this message translates to:
  /// **'Keep prayer notification'**
  String get keepNotification;

  /// No description provided for @keepNotificationNote.
  ///
  /// In en, this message translates to:
  /// **'Next prayer stays in the status bar'**
  String get keepNotificationNote;

  /// No description provided for @didYouPrayToggle.
  ///
  /// In en, this message translates to:
  /// **'Did you pray?'**
  String get didYouPrayToggle;

  /// No description provided for @didYouPrayNote.
  ///
  /// In en, this message translates to:
  /// **'After the silent window, if not marked'**
  String get didYouPrayNote;

  /// No description provided for @soundFor.
  ///
  /// In en, this message translates to:
  /// **'Sound for {prayer}'**
  String soundFor(String prayer);

  /// No description provided for @sound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// No description provided for @playSound.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playSound;

  /// No description provided for @stopSound.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopSound;

  /// No description provided for @chooseSoundFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a sound file'**
  String get chooseSoundFile;

  /// No description provided for @useAlarmSound.
  ///
  /// In en, this message translates to:
  /// **'Use the phone\'s alarm sound'**
  String get useAlarmSound;

  /// No description provided for @headsUp.
  ///
  /// In en, this message translates to:
  /// **'Heads-up'**
  String get headsUp;

  /// No description provided for @beforeJamaat.
  ///
  /// In en, this message translates to:
  /// **'Before jamaat'**
  String get beforeJamaat;

  /// No description provided for @beforeKhutbah.
  ///
  /// In en, this message translates to:
  /// **'Before khutbah'**
  String get beforeKhutbah;

  /// No description provided for @offLabel.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offLabel;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String minutesShort(String n);

  /// No description provided for @playTest.
  ///
  /// In en, this message translates to:
  /// **'Play a test now'**
  String get playTest;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get increase;

  /// No description provided for @silenceForJamaat.
  ///
  /// In en, this message translates to:
  /// **'Silence for jamaat'**
  String get silenceForJamaat;

  /// No description provided for @silenceForJamaatNote.
  ///
  /// In en, this message translates to:
  /// **'Timed from each jamaat, not the prayer start'**
  String get silenceForJamaatNote;

  /// No description provided for @todayHeading.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayHeading;

  /// No description provided for @silentDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get silentDone;

  /// No description provided for @silentLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get silentLater;

  /// No description provided for @silentNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get silentNow;

  /// No description provided for @silentInMin.
  ///
  /// In en, this message translates to:
  /// **'In {duration}'**
  String silentInMin(String duration);

  /// No description provided for @silentStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get silentStart;

  /// No description provided for @silentStartNote.
  ///
  /// In en, this message translates to:
  /// **'{n} min before jamaat, never before the adhan'**
  String silentStartNote(String n);

  /// No description provided for @silentStay.
  ///
  /// In en, this message translates to:
  /// **'Stay silent'**
  String get silentStay;

  /// No description provided for @silentStayNote.
  ///
  /// In en, this message translates to:
  /// **'{n} min after jamaat'**
  String silentStayNote(String n);

  /// No description provided for @silentJumuahBefore.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah, before khutbah'**
  String get silentJumuahBefore;

  /// No description provided for @silentJumuahAfter.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah, after the last jamaat'**
  String get silentJumuahAfter;

  /// No description provided for @silentMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get silentMode;

  /// No description provided for @modeDnd.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb'**
  String get modeDnd;

  /// No description provided for @modeVibrate.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get modeVibrate;

  /// No description provided for @modeSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get modeSilent;

  /// No description provided for @dndAllowed.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb access allowed. The adhan and your alarms always sound.'**
  String get dndAllowed;

  /// No description provided for @dndNeeded.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent needs Do Not Disturb access.'**
  String get dndNeeded;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get allowed;

  /// No description provided for @reliability.
  ///
  /// In en, this message translates to:
  /// **'Alerts not arriving?'**
  String get reliability;

  /// No description provided for @permNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permNotifications;

  /// No description provided for @permExactAlarms.
  ///
  /// In en, this message translates to:
  /// **'Alarms at exact times'**
  String get permExactAlarms;

  /// No description provided for @permBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery: unrestricted'**
  String get permBattery;

  /// No description provided for @permFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full-screen alerts'**
  String get permFullScreen;

  /// No description provided for @permDnd.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb access'**
  String get permDnd;

  /// No description provided for @nextAlertAt.
  ///
  /// In en, this message translates to:
  /// **'Next alert {time}'**
  String nextAlertAt(String time);

  /// No description provided for @noAlertsPlanned.
  ///
  /// In en, this message translates to:
  /// **'No alerts planned'**
  String get noAlertsPlanned;

  /// No description provided for @timing.
  ///
  /// In en, this message translates to:
  /// **'Timing'**
  String get timing;

  /// No description provided for @howDidYouPray.
  ///
  /// In en, this message translates to:
  /// **'How did you pray {prayer}?'**
  String howDidYouPray(String prayer);

  /// No description provided for @markSheetWhen.
  ///
  /// In en, this message translates to:
  /// **'{day}, {start} to {end}'**
  String markSheetWhen(String day, String start, String end);

  /// No description provided for @removeMark.
  ///
  /// In en, this message translates to:
  /// **'Remove mark'**
  String get removeMark;

  /// No description provided for @markedMadeUp.
  ///
  /// In en, this message translates to:
  /// **'{prayer} marked made up (qaza)'**
  String markedMadeUp(String prayer);

  /// No description provided for @markedMissed.
  ///
  /// In en, this message translates to:
  /// **'{prayer} marked missed'**
  String markedMissed(String prayer);

  /// No description provided for @markedRemoved.
  ///
  /// In en, this message translates to:
  /// **'{prayer} mark removed'**
  String markedRemoved(String prayer);

  /// No description provided for @choiceJamaatNote.
  ///
  /// In en, this message translates to:
  /// **'27 times the reward'**
  String get choiceJamaatNote;

  /// No description provided for @choiceLateNote.
  ///
  /// In en, this message translates to:
  /// **'After its preferred time, still within its time'**
  String get choiceLateNote;

  /// No description provided for @choiceMadeUpNote.
  ///
  /// In en, this message translates to:
  /// **'Prayed after its time ended'**
  String get choiceMadeUpNote;

  /// No description provided for @choiceMissedNote.
  ///
  /// In en, this message translates to:
  /// **'Not prayed yet. Adds it to the make-up list'**
  String get choiceMissedNote;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @tabWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get tabWeek;

  /// No description provided for @tabMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get tabMonth;

  /// No description provided for @tabYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get tabYear;

  /// No description provided for @rangeTo.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String rangeTo(String from, String to);

  /// No description provided for @weekHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a prayer to mark how you prayed it, or a date to open that day. On Fridays the second column is Jumu’ah.'**
  String get weekHint;

  /// No description provided for @dayToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayToday;

  /// No description provided for @zeroDayNote.
  ///
  /// In en, this message translates to:
  /// **'Nothing marked as prayed. Mark what you prayed, or add the rest to make up.'**
  String get zeroDayNote;

  /// No description provided for @addRestToMakeUp.
  ///
  /// In en, this message translates to:
  /// **'Add the rest to make up'**
  String get addRestToMakeUp;

  /// No description provided for @openOnToday.
  ///
  /// In en, this message translates to:
  /// **'Open on Today'**
  String get openOnToday;

  /// No description provided for @yearHint.
  ///
  /// In en, this message translates to:
  /// **'Each square is a day. Darker means more prayers prayed; red is a day with none.'**
  String get yearHint;

  /// No description provided for @makeUpTitle.
  ///
  /// In en, this message translates to:
  /// **'To make up'**
  String get makeUpTitle;

  /// No description provided for @madeUpAction.
  ///
  /// In en, this message translates to:
  /// **'Made up'**
  String get madeUpAction;

  /// No description provided for @madeUpRecently.
  ///
  /// In en, this message translates to:
  /// **'Made up recently'**
  String get madeUpRecently;

  /// No description provided for @makeUpNote.
  ///
  /// In en, this message translates to:
  /// **'A made-up prayer stays in your record as made up, on every device that shares it.'**
  String get makeUpNote;

  /// No description provided for @makeUpEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to make up.'**
  String get makeUpEmpty;

  /// No description provided for @prayerOnDay.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, {day}'**
  String prayerOnDay(String prayer, String day);

  /// No description provided for @notYetMarked.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get notYetMarked;

  /// No description provided for @laterToday.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get laterToday;

  /// No description provided for @owedLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 prayer to make up} other{{count} prayers to make up}}'**
  String owedLine(int count);

  /// No description provided for @owedOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 prayer} other{{count} prayers}}, oldest first'**
  String owedOldestFirst(int count);

  /// No description provided for @monthSummary.
  ///
  /// In en, this message translates to:
  /// **'{prayed} of {total} prayed, {jamaat} with jamaat'**
  String monthSummary(int prayed, int total, int jamaat);

  /// No description provided for @schoolSetsEvery.
  ///
  /// In en, this message translates to:
  /// **'School (sets every rule; new users start on Hanafi)'**
  String get schoolSetsEvery;

  /// No description provided for @schoolNoteHanafi.
  ///
  /// In en, this message translates to:
  /// **'Asr at two shadow lengths; Maghrib until Isha starts'**
  String get schoolNoteHanafi;

  /// No description provided for @schoolNoteShafii.
  ///
  /// In en, this message translates to:
  /// **'Asr at one shadow length; Maghrib until the red twilight'**
  String get schoolNoteShafii;

  /// No description provided for @schoolNoteMaliki.
  ///
  /// In en, this message translates to:
  /// **'Asr at one shadow length; a short preferred Maghrib'**
  String get schoolNoteMaliki;

  /// No description provided for @schoolNoteHanbali.
  ///
  /// In en, this message translates to:
  /// **'Asr at one shadow length; Maghrib until the red twilight'**
  String get schoolNoteHanbali;

  /// No description provided for @schoolNoteJafari.
  ///
  /// In en, this message translates to:
  /// **'Maghrib when the eastern redness is gone; until Islamic midnight'**
  String get schoolNoteJafari;

  /// No description provided for @todayWith.
  ///
  /// In en, this message translates to:
  /// **'Today in {city} with {school}'**
  String todayWith(String city, String school);

  /// No description provided for @lateAfterLabel.
  ///
  /// In en, this message translates to:
  /// **'Counts as late after'**
  String get lateAfterLabel;

  /// No description provided for @lateEndOfTime.
  ///
  /// In en, this message translates to:
  /// **'End of the prayer’s time'**
  String get lateEndOfTime;

  /// No description provided for @lateEndOfPreferred.
  ///
  /// In en, this message translates to:
  /// **'End of its preferred time'**
  String get lateEndOfPreferred;

  /// No description provided for @lateWarn.
  ///
  /// In en, this message translates to:
  /// **'With this default, Late is never used: a prayer after its time is Made up (qaza).'**
  String get lateWarn;

  /// No description provided for @methodLabel.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get methodLabel;

  /// No description provided for @methodKarachi.
  ///
  /// In en, this message translates to:
  /// **'University of Islamic Sciences, Karachi (18°, 18°)'**
  String get methodKarachi;

  /// No description provided for @methodJafari.
  ///
  /// In en, this message translates to:
  /// **'Jafari, Leva Institute, Qom (16°, 14°)'**
  String get methodJafari;

  /// No description provided for @rulesEachPrayer.
  ///
  /// In en, this message translates to:
  /// **'Rules for each prayer'**
  String get rulesEachPrayer;

  /// No description provided for @allOnDefault.
  ///
  /// In en, this message translates to:
  /// **'All on school default'**
  String get allOnDefault;

  /// No description provided for @nChanged.
  ///
  /// In en, this message translates to:
  /// **'{n} changed'**
  String nChanged(String n);

  /// No description provided for @rulesIntro.
  ///
  /// In en, this message translates to:
  /// **'School: {school}. Change only what your masjid does differently.'**
  String rulesIntro(String school);

  /// No description provided for @schoolDefault.
  ///
  /// In en, this message translates to:
  /// **'School default ({value})'**
  String schoolDefault(String value);

  /// No description provided for @tagSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get tagSchool;

  /// No description provided for @tagChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get tagChanged;

  /// No description provided for @ruleStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts at'**
  String get ruleStartsAt;

  /// No description provided for @rulePreferredUntil.
  ///
  /// In en, this message translates to:
  /// **'Preferred until'**
  String get rulePreferredUntil;

  /// No description provided for @ruleEndsAt.
  ///
  /// In en, this message translates to:
  /// **'Ends at'**
  String get ruleEndsAt;

  /// No description provided for @rulesPhaseNote.
  ///
  /// In en, this message translates to:
  /// **'After a prayer’s preferred time it is disliked until it ends; Today shows that part in amber. The ending-soon time before it counts as late shows in red.'**
  String get rulesPhaseNote;

  /// No description provided for @optDawn18.
  ///
  /// In en, this message translates to:
  /// **'Dawn, sun 18° below'**
  String get optDawn18;

  /// No description provided for @optDawn15.
  ///
  /// In en, this message translates to:
  /// **'Dawn, sun 15° below'**
  String get optDawn15;

  /// No description provided for @optDawn19_5.
  ///
  /// In en, this message translates to:
  /// **'Dawn, sun 19.5° below'**
  String get optDawn19_5;

  /// No description provided for @optLightSpreads.
  ///
  /// In en, this message translates to:
  /// **'Light spreads, about 30 min before sunrise'**
  String get optLightSpreads;

  /// No description provided for @optNoPreferred.
  ///
  /// In en, this message translates to:
  /// **'No preferred end'**
  String get optNoPreferred;

  /// No description provided for @optTransit.
  ///
  /// In en, this message translates to:
  /// **'Sun passes its highest point'**
  String get optTransit;

  /// No description provided for @optPlus3.
  ///
  /// In en, this message translates to:
  /// **'3 min after, to be safe'**
  String get optPlus3;

  /// No description provided for @optPlus5.
  ///
  /// In en, this message translates to:
  /// **'5 min after, to be safe'**
  String get optPlus5;

  /// No description provided for @optOneShadow.
  ///
  /// In en, this message translates to:
  /// **'One shadow length'**
  String get optOneShadow;

  /// No description provided for @optTwoShadows.
  ///
  /// In en, this message translates to:
  /// **'Two shadow lengths'**
  String get optTwoShadows;

  /// No description provided for @optSunYellow.
  ///
  /// In en, this message translates to:
  /// **'Sun turns yellow, about 20 min before sunset'**
  String get optSunYellow;

  /// No description provided for @optShadowTwice.
  ///
  /// In en, this message translates to:
  /// **'Shadow twice its length'**
  String get optShadowTwice;

  /// No description provided for @optSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get optSunset;

  /// No description provided for @optEasternRedness.
  ///
  /// In en, this message translates to:
  /// **'Eastern redness gone'**
  String get optEasternRedness;

  /// No description provided for @optIshaStarts.
  ///
  /// In en, this message translates to:
  /// **'Isha starts'**
  String get optIshaStarts;

  /// No description provided for @optRed15.
  ///
  /// In en, this message translates to:
  /// **'Red twilight gone, 15°'**
  String get optRed15;

  /// No description provided for @optRed12.
  ///
  /// In en, this message translates to:
  /// **'Red twilight gone, 12° (cautious)'**
  String get optRed12;

  /// No description provided for @optMidnight.
  ///
  /// In en, this message translates to:
  /// **'Islamic midnight'**
  String get optMidnight;

  /// No description provided for @optStarsAppear.
  ///
  /// In en, this message translates to:
  /// **'Stars appear, about 35 min after sunset'**
  String get optStarsAppear;

  /// No description provided for @optShortWindow.
  ///
  /// In en, this message translates to:
  /// **'Short window, about 25 min after sunset'**
  String get optShortWindow;

  /// No description provided for @optFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get optFajr;

  /// No description provided for @optFirstThird.
  ///
  /// In en, this message translates to:
  /// **'First third of the night'**
  String get optFirstThird;

  /// No description provided for @ruleFajrEndsSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get ruleFajrEndsSunrise;

  /// No description provided for @ruleDhuhrEndsAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr starts (Asr rule below)'**
  String get ruleDhuhrEndsAsr;

  /// No description provided for @ruleAsrEndsSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get ruleAsrEndsSunset;

  /// No description provided for @jamaatTimes.
  ///
  /// In en, this message translates to:
  /// **'Jamaat times'**
  String get jamaatTimes;

  /// No description provided for @masjidName.
  ///
  /// In en, this message translates to:
  /// **'Masjid name'**
  String get masjidName;

  /// No description provided for @masjidNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example Masjid Tooba'**
  String get masjidNameHint;

  /// No description provided for @jamaatIntro.
  ///
  /// In en, this message translates to:
  /// **'Times come from these rules. The jamaat heads-up and auto-silent move when a time changes.'**
  String get jamaatIntro;

  /// No description provided for @noJamaat.
  ///
  /// In en, this message translates to:
  /// **'No jamaat time'**
  String get noJamaat;

  /// No description provided for @ruleFixedAt.
  ///
  /// In en, this message translates to:
  /// **'Fixed at {time}'**
  String ruleFixedAt(String time);

  /// No description provided for @ruleAfterStart.
  ///
  /// In en, this message translates to:
  /// **'{n} min after the start'**
  String ruleAfterStart(String n);

  /// No description provided for @ruleBeforeEnd.
  ///
  /// In en, this message translates to:
  /// **'{n} min before the end'**
  String ruleBeforeEnd(String n);

  /// No description provided for @ruleBeforeSunrise.
  ///
  /// In en, this message translates to:
  /// **'{n} min before sunrise'**
  String ruleBeforeSunrise(String n);

  /// No description provided for @ruleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly: latest start that week + {n} min'**
  String ruleWeekly(String n);

  /// No description provided for @roundedDown.
  ///
  /// In en, this message translates to:
  /// **'Rounded down to {n}'**
  String roundedDown(String n);

  /// No description provided for @roundedUp.
  ///
  /// In en, this message translates to:
  /// **'Rounded up to {n}'**
  String roundedUp(String n);

  /// No description provided for @roundedNearest.
  ///
  /// In en, this message translates to:
  /// **'Rounded to {n}'**
  String roundedNearest(String n);

  /// No description provided for @noRounding.
  ///
  /// In en, this message translates to:
  /// **'No rounding'**
  String get noRounding;

  /// No description provided for @atLeastAfter.
  ///
  /// In en, this message translates to:
  /// **'at least {n} min after the start'**
  String atLeastAfter(String n);

  /// No description provided for @jumuahRule.
  ///
  /// In en, this message translates to:
  /// **'Khutbah {khutbah}, jamaat {jamaats}'**
  String jumuahRule(String khutbah, String jamaats);

  /// No description provided for @jumuahSameAsDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Same as Dhuhr'**
  String get jumuahSameAsDhuhr;

  /// No description provided for @howMasjidSets.
  ///
  /// In en, this message translates to:
  /// **'How the masjid sets it'**
  String get howMasjidSets;

  /// No description provided for @kindFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed time'**
  String get kindFixed;

  /// No description provided for @kindFixedNote.
  ///
  /// In en, this message translates to:
  /// **'Same clock time every day'**
  String get kindFixedNote;

  /// No description provided for @kindAfter.
  ///
  /// In en, this message translates to:
  /// **'After the adhan'**
  String get kindAfter;

  /// No description provided for @kindAfterNote.
  ///
  /// In en, this message translates to:
  /// **'Minutes after the start time'**
  String get kindAfterNote;

  /// No description provided for @kindBefore.
  ///
  /// In en, this message translates to:
  /// **'Before the end'**
  String get kindBefore;

  /// No description provided for @kindBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'Minutes before the prayer ends (sunrise for Fajr)'**
  String get kindBeforeNote;

  /// No description provided for @kindWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get kindWeekly;

  /// No description provided for @kindWeeklyNote.
  ///
  /// In en, this message translates to:
  /// **'One time per week, from that week’s latest start'**
  String get kindWeeklyNote;

  /// No description provided for @kindNone.
  ///
  /// In en, this message translates to:
  /// **'No jamaat'**
  String get kindNone;

  /// No description provided for @kindNoneNote.
  ///
  /// In en, this message translates to:
  /// **'No heads-up or auto-silent for this prayer'**
  String get kindNoneNote;

  /// No description provided for @timeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeLabel;

  /// No description provided for @minutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutesLabel;

  /// No description provided for @roundResult.
  ///
  /// In en, this message translates to:
  /// **'Round the result'**
  String get roundResult;

  /// No description provided for @roundOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get roundOff;

  /// No description provided for @roundDown.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get roundDown;

  /// No description provided for @roundNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get roundNearest;

  /// No description provided for @roundUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get roundUp;

  /// No description provided for @limits.
  ///
  /// In en, this message translates to:
  /// **'Limits'**
  String get limits;

  /// No description provided for @neverBefore.
  ///
  /// In en, this message translates to:
  /// **'Never before'**
  String get neverBefore;

  /// No description provided for @neverAfter.
  ///
  /// In en, this message translates to:
  /// **'Never after'**
  String get neverAfter;

  /// No description provided for @minAfterAdhan.
  ///
  /// In en, this message translates to:
  /// **'At least this long after the adhan'**
  String get minAfterAdhan;

  /// No description provided for @minAfterAdhanNote.
  ///
  /// In en, this message translates to:
  /// **'{n} min, time for the sunnah prayers'**
  String minAfterAdhanNote(String n);

  /// No description provided for @next14Days.
  ///
  /// In en, this message translates to:
  /// **'Next 14 days'**
  String get next14Days;

  /// No description provided for @changesTag.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get changesTag;

  /// No description provided for @saveRule.
  ///
  /// In en, this message translates to:
  /// **'Save {prayer} rule'**
  String saveRule(String prayer);

  /// No description provided for @jamaatRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer} jamaat'**
  String jamaatRuleTitle(String prayer);

  /// No description provided for @khutbah.
  ///
  /// In en, this message translates to:
  /// **'Khutbah'**
  String get khutbah;

  /// No description provided for @jamaatN.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {n}'**
  String jamaatN(String n);

  /// No description provided for @addJamaat.
  ///
  /// In en, this message translates to:
  /// **'Add a jamaat'**
  String get addJamaat;

  /// No description provided for @removeLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeLabel;

  /// No description provided for @jumuahHasOwn.
  ///
  /// In en, this message translates to:
  /// **'Jumu’ah has its own times'**
  String get jumuahHasOwn;

  /// No description provided for @setTime.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get setTime;

  /// No description provided for @locations.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get locations;

  /// No description provided for @currentPlace.
  ///
  /// In en, this message translates to:
  /// **'Current place'**
  String get currentPlace;

  /// No description provided for @coordsZone.
  ///
  /// In en, this message translates to:
  /// **'{lat}, {lon}, {zone}'**
  String coordsZone(String lat, String lon, String zone);

  /// No description provided for @updateAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Update automatically'**
  String get updateAutomatically;

  /// No description provided for @updateAutomaticallyNote.
  ///
  /// In en, this message translates to:
  /// **'Checks your location 30 min before each prayer'**
  String get updateAutomaticallyNote;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @addPlace.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get addPlace;

  /// No description provided for @searchCity.
  ///
  /// In en, this message translates to:
  /// **'Search a city'**
  String get searchCity;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'City or country'**
  String get searchHint;

  /// No description provided for @useCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get useCurrentLocation;

  /// No description provided for @enterCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Enter coordinates'**
  String get enterCoordinates;

  /// No description provided for @cities.
  ///
  /// In en, this message translates to:
  /// **'Cities'**
  String get cities;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get placeName;

  /// No description provided for @useThese.
  ///
  /// In en, this message translates to:
  /// **'Use these'**
  String get useThese;

  /// No description provided for @locating.
  ///
  /// In en, this message translates to:
  /// **'Finding where you are…'**
  String get locating;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location is off for this app. Search a city instead, or allow location in Android settings.'**
  String get locationDenied;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not find your location. Search a city instead.'**
  String get locationUnavailable;

  /// No description provided for @noCities.
  ///
  /// In en, this message translates to:
  /// **'No city found. Try another spelling, or enter coordinates.'**
  String get noCities;

  /// No description provided for @myLocation.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get myLocation;

  /// No description provided for @removePlace.
  ///
  /// In en, this message translates to:
  /// **'Remove {place}'**
  String removePlace(String place);

  /// No description provided for @movedTo.
  ///
  /// In en, this message translates to:
  /// **'Times now for {place}'**
  String movedTo(String place);

  /// No description provided for @hijriDate.
  ///
  /// In en, this message translates to:
  /// **'Hijri date'**
  String get hijriDate;

  /// No description provided for @hijriToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String hijriToday(String date);

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @srcPakistan.
  ///
  /// In en, this message translates to:
  /// **'Pakistan, Ruet-e-Hilal Committee'**
  String get srcPakistan;

  /// No description provided for @srcPakistanNote.
  ///
  /// In en, this message translates to:
  /// **'The date in Pakistani newspapers, announced after the moon sighting on the evening of the 29th. Until then the app shows the expected date.'**
  String get srcPakistanNote;

  /// No description provided for @srcCalculated.
  ///
  /// In en, this message translates to:
  /// **'Calculated'**
  String get srcCalculated;

  /// No description provided for @srcCalculatedNote.
  ///
  /// In en, this message translates to:
  /// **'The tabular calendar: known years ahead, good for planning; often a day ahead of sighting.'**
  String get srcCalculatedNote;

  /// No description provided for @adjustByHand.
  ///
  /// In en, this message translates to:
  /// **'Adjust by hand'**
  String get adjustByHand;

  /// No description provided for @adjustByHandNote.
  ///
  /// In en, this message translates to:
  /// **'If your masjid or local committee differs'**
  String get adjustByHandNote;

  /// No description provided for @adjustDays.
  ///
  /// In en, this message translates to:
  /// **'{n} days'**
  String adjustDays(String n);

  /// No description provided for @newDateAtMaghrib.
  ///
  /// In en, this message translates to:
  /// **'New date at Maghrib'**
  String get newDateAtMaghrib;

  /// No description provided for @newDateAtMaghribNote.
  ///
  /// In en, this message translates to:
  /// **'The Hijri day begins at sunset'**
  String get newDateAtMaghribNote;

  /// No description provided for @moreSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get moreSettings;

  /// No description provided for @groupPrayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get groupPrayerTimes;

  /// No description provided for @groupAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get groupAlerts;

  /// No description provided for @groupLook.
  ///
  /// In en, this message translates to:
  /// **'Look and language'**
  String get groupLook;

  /// No description provided for @groupAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get groupAbout;

  /// No description provided for @atJamaat.
  ///
  /// In en, this message translates to:
  /// **'At jamaat'**
  String get atJamaat;

  /// No description provided for @masjidTimetable.
  ///
  /// In en, this message translates to:
  /// **'Masjid rules'**
  String get masjidTimetable;

  /// No description provided for @setUpAgain.
  ///
  /// In en, this message translates to:
  /// **'Set up again'**
  String get setUpAgain;

  /// No description provided for @sunAndMoonRow.
  ///
  /// In en, this message translates to:
  /// **'Sun and moon'**
  String get sunAndMoonRow;

  /// No description provided for @youFace.
  ///
  /// In en, this message translates to:
  /// **'You face'**
  String get youFace;

  /// No description provided for @turnLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn left'**
  String get turnLeft;

  /// No description provided for @turnRight.
  ///
  /// In en, this message translates to:
  /// **'Turn right'**
  String get turnRight;

  /// No description provided for @facingQibla.
  ///
  /// In en, this message translates to:
  /// **'Facing the Qibla'**
  String get facingQibla;

  /// No description provided for @qiblaFrom.
  ///
  /// In en, this message translates to:
  /// **'Qibla {deg}° from true north, {dir}'**
  String qiblaFrom(String deg, String dir);

  /// No description provided for @kmToKaaba.
  ///
  /// In en, this message translates to:
  /// **'{city}, {km} km to the Kaaba'**
  String kmToKaaba(String city, String km);

  /// No description provided for @accuracyGood.
  ///
  /// In en, this message translates to:
  /// **'Accuracy good. Hold the phone flat; keep it away from metal.'**
  String get accuracyGood;

  /// No description provided for @accuracyLow.
  ///
  /// In en, this message translates to:
  /// **'Accuracy low. Move the phone in a figure 8 a few times.'**
  String get accuracyLow;

  /// No description provided for @holdFlat.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone flat.'**
  String get holdFlat;

  /// No description provided for @noCompass.
  ///
  /// In en, this message translates to:
  /// **'This phone has no compass. Face {deg}° from north: use the sun or a paper compass.'**
  String noCompass(String deg);

  /// No description provided for @dirN.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get dirN;

  /// No description provided for @dirNE.
  ///
  /// In en, this message translates to:
  /// **'north-east'**
  String get dirNE;

  /// No description provided for @dirE.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get dirE;

  /// No description provided for @dirSE.
  ///
  /// In en, this message translates to:
  /// **'south-east'**
  String get dirSE;

  /// No description provided for @dirS.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get dirS;

  /// No description provided for @dirSW.
  ///
  /// In en, this message translates to:
  /// **'south-west'**
  String get dirSW;

  /// No description provided for @dirW.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get dirW;

  /// No description provided for @dirNW.
  ///
  /// In en, this message translates to:
  /// **'north-west'**
  String get dirNW;

  /// No description provided for @skyTitle.
  ///
  /// In en, this message translates to:
  /// **'{place}, {day}'**
  String skyTitle(String place, String day);

  /// No description provided for @sunLabel.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sunLabel;

  /// No description provided for @sunUp.
  ///
  /// In en, this message translates to:
  /// **'{deg}° above the horizon'**
  String sunUp(String deg);

  /// No description provided for @sunDown.
  ///
  /// In en, this message translates to:
  /// **'{deg}° below the horizon'**
  String sunDown(String deg);

  /// No description provided for @shadowLabel.
  ///
  /// In en, this message translates to:
  /// **'A person’s shadow'**
  String get shadowLabel;

  /// No description provided for @shadowTimes.
  ///
  /// In en, this message translates to:
  /// **'{x} times their height'**
  String shadowTimes(String x);

  /// No description provided for @shadowNone.
  ///
  /// In en, this message translates to:
  /// **'No shadow: the sun is down'**
  String get shadowNone;

  /// No description provided for @moonLabel.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get moonLabel;

  /// No description provided for @moonPhaseLine.
  ///
  /// In en, this message translates to:
  /// **'{phase}, {pct}% lit'**
  String moonPhaseLine(String phase, String pct);

  /// No description provided for @phaseNew.
  ///
  /// In en, this message translates to:
  /// **'New moon'**
  String get phaseNew;

  /// No description provided for @phaseWaxingCrescent.
  ///
  /// In en, this message translates to:
  /// **'Waxing crescent'**
  String get phaseWaxingCrescent;

  /// No description provided for @phaseFirstQuarter.
  ///
  /// In en, this message translates to:
  /// **'First quarter'**
  String get phaseFirstQuarter;

  /// No description provided for @phaseWaxingGibbous.
  ///
  /// In en, this message translates to:
  /// **'Waxing gibbous'**
  String get phaseWaxingGibbous;

  /// No description provided for @phaseFull.
  ///
  /// In en, this message translates to:
  /// **'Full moon'**
  String get phaseFull;

  /// No description provided for @phaseWaningGibbous.
  ///
  /// In en, this message translates to:
  /// **'Waning gibbous'**
  String get phaseWaningGibbous;

  /// No description provided for @phaseLastQuarter.
  ///
  /// In en, this message translates to:
  /// **'Last quarter'**
  String get phaseLastQuarter;

  /// No description provided for @phaseWaningCrescent.
  ///
  /// In en, this message translates to:
  /// **'Waning crescent'**
  String get phaseWaningCrescent;

  /// No description provided for @nextNewMoon.
  ///
  /// In en, this message translates to:
  /// **'New moon {when}, about {time}'**
  String nextNewMoon(String when, String time);

  /// No description provided for @daylight.
  ///
  /// In en, this message translates to:
  /// **'Daylight'**
  String get daylight;

  /// No description provided for @daylightLine.
  ///
  /// In en, this message translates to:
  /// **'Sunrise {rise}, sunset {set}: {length} of daylight'**
  String daylightLine(String rise, String set, String length);

  /// No description provided for @daylightChange.
  ///
  /// In en, this message translates to:
  /// **'{diff} shorter than a week ago'**
  String daylightChange(String diff);

  /// No description provided for @daylightLonger.
  ///
  /// In en, this message translates to:
  /// **'{diff} longer than a week ago'**
  String daylightLonger(String diff);

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get appName;

  /// No description provided for @welcomeLine.
  ///
  /// In en, this message translates to:
  /// **'Prayer times with your masjid’s jamaat, a silent phone at the right moment, and a record of every prayer.'**
  String get welcomeLine;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String stepOf(String n, String total);

  /// No description provided for @whereDoYouPray.
  ///
  /// In en, this message translates to:
  /// **'Where do you pray?'**
  String get whereDoYouPray;

  /// No description provided for @whereNote.
  ///
  /// In en, this message translates to:
  /// **'Times are worked out for this place. You can add more later.'**
  String get whereNote;

  /// No description provided for @useMyLocationNote.
  ///
  /// In en, this message translates to:
  /// **'Keeps up when you travel'**
  String get useMyLocationNote;

  /// No description provided for @searchCityNote.
  ///
  /// In en, this message translates to:
  /// **'Karachi, Lahore, London…'**
  String get searchCityNote;

  /// No description provided for @chosenPlace.
  ///
  /// In en, this message translates to:
  /// **'Times for {place}'**
  String chosenPlace(String place);

  /// No description provided for @whichSchool.
  ///
  /// In en, this message translates to:
  /// **'Which school do you follow?'**
  String get whichSchool;

  /// No description provided for @whichSchoolNote.
  ///
  /// In en, this message translates to:
  /// **'It sets when Asr starts, how long Maghrib lasts and each prayer’s best time. You can change single rules later.'**
  String get whichSchoolNote;

  /// No description provided for @asrAt.
  ///
  /// In en, this message translates to:
  /// **'Asr {time}'**
  String asrAt(String time);

  /// No description provided for @notSureSchool.
  ///
  /// In en, this message translates to:
  /// **'Not sure? Most masjids in Pakistan follow Hanafi. Ask your imam, or match your masjid’s Asr time.'**
  String get notSureSchool;

  /// No description provided for @whenIsJamaat.
  ///
  /// In en, this message translates to:
  /// **'When is jamaat at your masjid?'**
  String get whenIsJamaat;

  /// No description provided for @whenIsJamaatNote.
  ///
  /// In en, this message translates to:
  /// **'Alerts, reminders and the silent phone all follow jamaat. Fine-tune each prayer later.'**
  String get whenIsJamaatNote;

  /// No description provided for @presetSelf.
  ///
  /// In en, this message translates to:
  /// **'Set each prayer myself'**
  String get presetSelf;

  /// No description provided for @presetSelfNote.
  ///
  /// In en, this message translates to:
  /// **'Starts with typical times: Fajr 60 min before sunrise, Dhuhr 1:30, Asr 15 min after it starts, Maghrib 5 min after sunset, Isha the same time all week. Jamaat times opens after setup to change any'**
  String get presetSelfNote;

  /// No description provided for @presetHome.
  ///
  /// In en, this message translates to:
  /// **'I pray at home'**
  String get presetHome;

  /// No description provided for @presetHomeNote.
  ///
  /// In en, this message translates to:
  /// **'No jamaat; alerts at the start time'**
  String get presetHomeNote;

  /// No description provided for @letAlertsArrive.
  ///
  /// In en, this message translates to:
  /// **'Let alerts arrive on time'**
  String get letAlertsArrive;

  /// No description provided for @letAlertsNote.
  ///
  /// In en, this message translates to:
  /// **'Each one is asked for separately. Skip any you don’t need.'**
  String get letAlertsNote;

  /// No description provided for @whyNotifications.
  ///
  /// In en, this message translates to:
  /// **'For prayer, jamaat and ending alerts'**
  String get whyNotifications;

  /// No description provided for @whyExact.
  ///
  /// In en, this message translates to:
  /// **'So alerts fire to the minute'**
  String get whyExact;

  /// No description provided for @whyBattery.
  ///
  /// In en, this message translates to:
  /// **'Stops Android pausing the app'**
  String get whyBattery;

  /// No description provided for @whyDnd.
  ///
  /// In en, this message translates to:
  /// **'Only for auto-silent at jamaat'**
  String get whyDnd;

  /// No description provided for @timesShown.
  ///
  /// In en, this message translates to:
  /// **'Times shown'**
  String get timesShown;

  /// No description provided for @timesShownIntro.
  ///
  /// In en, this message translates to:
  /// **'The five prayers always show. Pick the extra times for Today, widgets and the watch.'**
  String get timesShownIntro;

  /// No description provided for @nTimes.
  ///
  /// In en, this message translates to:
  /// **'{n} times'**
  String nTimes(String n);

  /// No description provided for @showJamaatColumn.
  ///
  /// In en, this message translates to:
  /// **'Jamaat column'**
  String get showJamaatColumn;

  /// No description provided for @showJamaatColumnNote.
  ///
  /// In en, this message translates to:
  /// **'Under each start time'**
  String get showJamaatColumnNote;

  /// No description provided for @showImsakNote.
  ///
  /// In en, this message translates to:
  /// **'Stop eating before Fajr'**
  String get showImsakNote;

  /// No description provided for @showSunriseNote.
  ///
  /// In en, this message translates to:
  /// **'When Fajr ends'**
  String get showSunriseNote;

  /// No description provided for @showDuhaNote.
  ///
  /// In en, this message translates to:
  /// **'Forenoon prayer'**
  String get showDuhaNote;

  /// No description provided for @showMidnightNote.
  ///
  /// In en, this message translates to:
  /// **'When Isha ends (Hanafi preferred time)'**
  String get showMidnightNote;

  /// No description provided for @showQiyamNote.
  ///
  /// In en, this message translates to:
  /// **'Last third of the night'**
  String get showQiyamNote;

  /// No description provided for @showTomorrowFajr.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow’s Fajr'**
  String get showTomorrowFajr;

  /// No description provided for @showTomorrowFajrNote.
  ///
  /// In en, this message translates to:
  /// **'After Isha'**
  String get showTomorrowFajrNote;

  /// No description provided for @showEndingTimes.
  ///
  /// In en, this message translates to:
  /// **'Ending times'**
  String get showEndingTimes;

  /// No description provided for @showEndingTimesNote.
  ///
  /// In en, this message translates to:
  /// **'The Ends column with each prayer’s preferred time'**
  String get showEndingTimesNote;

  /// No description provided for @languageNumbers.
  ///
  /// In en, this message translates to:
  /// **'Names and numbers'**
  String get languageNumbers;

  /// No description provided for @languageNote.
  ///
  /// In en, this message translates to:
  /// **'Today, widgets and the watch use these choices. The app itself stays in English.'**
  String get languageNote;

  /// No description provided for @digits.
  ///
  /// In en, this message translates to:
  /// **'Digits'**
  String get digits;

  /// No description provided for @digitsWestern.
  ///
  /// In en, this message translates to:
  /// **'Western'**
  String get digitsWestern;

  /// No description provided for @digitsUrdu.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get digitsUrdu;

  /// No description provided for @clock.
  ///
  /// In en, this message translates to:
  /// **'Clock'**
  String get clock;

  /// No description provided for @clock12.
  ///
  /// In en, this message translates to:
  /// **'12-hour'**
  String get clock12;

  /// No description provided for @clock24.
  ///
  /// In en, this message translates to:
  /// **'24-hour'**
  String get clock24;

  /// No description provided for @clockUrduNote.
  ///
  /// In en, this message translates to:
  /// **'In Urdu, the 12-hour clock names the part of the day: صبح، دوپہر، سہ پہر، شام، رات.'**
  String get clockUrduNote;

  /// No description provided for @exceptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Exceptions, these win over the rules'**
  String get exceptionsTitle;

  /// No description provided for @addException.
  ///
  /// In en, this message translates to:
  /// **'Add an exception'**
  String get addException;

  /// No description provided for @exceptionLine.
  ///
  /// In en, this message translates to:
  /// **'{prayer} {time}'**
  String exceptionLine(String prayer, String time);

  /// No description provided for @oneDay.
  ///
  /// In en, this message translates to:
  /// **'{day} only'**
  String oneDay(String day);

  /// No description provided for @newException.
  ///
  /// In en, this message translates to:
  /// **'New exception'**
  String get newException;

  /// No description provided for @prayerLabel.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get prayerLabel;

  /// No description provided for @fromDay.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromDay;

  /// No description provided for @toDay.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get toDay;

  /// No description provided for @wholeRamadan.
  ///
  /// In en, this message translates to:
  /// **'All of Ramadan {year}'**
  String wholeRamadan(String year);

  /// No description provided for @saveException.
  ///
  /// In en, this message translates to:
  /// **'Save exception'**
  String get saveException;

  /// No description provided for @removeException.
  ///
  /// In en, this message translates to:
  /// **'Remove exception'**
  String get removeException;

  /// No description provided for @wJamaatAt.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {time}'**
  String wJamaatAt(String time);

  /// No description provided for @wInMinAt.
  ///
  /// In en, this message translates to:
  /// **'In {minutes} at {masjid}'**
  String wInMinAt(String minutes, String masjid);

  /// No description provided for @wIn.
  ///
  /// In en, this message translates to:
  /// **'In {minutes}'**
  String wIn(String minutes);

  /// No description provided for @wTheMasjid.
  ///
  /// In en, this message translates to:
  /// **'the masjid'**
  String get wTheMasjid;

  /// No description provided for @wSilentFrom.
  ///
  /// In en, this message translates to:
  /// **'Silent {time}'**
  String wSilentFrom(String time);

  /// No description provided for @wToJamaat.
  ///
  /// In en, this message translates to:
  /// **'to jamaat'**
  String get wToJamaat;

  /// No description provided for @wToStart.
  ///
  /// In en, this message translates to:
  /// **'to {prayer}'**
  String wToStart(String prayer);

  /// No description provided for @wLeft.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get wLeft;

  /// No description provided for @wOfFive.
  ///
  /// In en, this message translates to:
  /// **'{n} of 5'**
  String wOfFive(String n);

  /// No description provided for @wMarkPrayed.
  ///
  /// In en, this message translates to:
  /// **'Mark {prayer} prayed'**
  String wMarkPrayed(String prayer);

  /// No description provided for @wAllMarked.
  ///
  /// In en, this message translates to:
  /// **'All marked today'**
  String get wAllMarked;

  /// No description provided for @wStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String wStarts(String time);

  /// No description provided for @widgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get widgetsTitle;

  /// No description provided for @widgetLook.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get widgetLook;

  /// No description provided for @lookAsApp.
  ///
  /// In en, this message translates to:
  /// **'As app'**
  String get lookAsApp;

  /// No description provided for @lookLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lookLight;

  /// No description provided for @lookDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get lookDark;

  /// No description provided for @lookClear.
  ///
  /// In en, this message translates to:
  /// **'See-through'**
  String get lookClear;

  /// No description provided for @widgetHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri date'**
  String get widgetHijri;

  /// No description provided for @widgetHijriNote.
  ///
  /// In en, this message translates to:
  /// **'Dropped first when the widget is narrow'**
  String get widgetHijriNote;

  /// No description provided for @widgetsIntro.
  ///
  /// In en, this message translates to:
  /// **'Five widgets: Next jamaat, Today, Countdown, Smart countdown and Tracker with a Mark prayed button. Add one here, or long-press the home screen, then Widgets. The home screen needs a free space for it.'**
  String get widgetsIntro;

  /// No description provided for @addWidget.
  ///
  /// In en, this message translates to:
  /// **'Add to home screen'**
  String get addWidget;

  /// No description provided for @widgetNext.
  ///
  /// In en, this message translates to:
  /// **'Next jamaat'**
  String get widgetNext;

  /// No description provided for @widgetToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get widgetToday;

  /// No description provided for @widgetCountdown.
  ///
  /// In en, this message translates to:
  /// **'Countdown'**
  String get widgetCountdown;

  /// No description provided for @widgetTracker.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get widgetTracker;

  /// No description provided for @widgetNextNote.
  ///
  /// In en, this message translates to:
  /// **'4 by 1: the next jamaat, minutes left and when the phone goes silent'**
  String get widgetNextNote;

  /// No description provided for @widgetTodayNote.
  ///
  /// In en, this message translates to:
  /// **'4 by 2: today’s five prayers with start and jamaat times'**
  String get widgetTodayNote;

  /// No description provided for @widgetCountdownNote.
  ///
  /// In en, this message translates to:
  /// **'2 by 2: minutes to the next jamaat'**
  String get widgetCountdownNote;

  /// No description provided for @widgetTrackerNote.
  ///
  /// In en, this message translates to:
  /// **'2 by 2: today’s marks and a Mark prayed button'**
  String get widgetTrackerNote;

  /// No description provided for @pinNotSupported.
  ///
  /// In en, this message translates to:
  /// **'This launcher can’t add widgets from the app. Long-press the home screen, then Widgets, then Prayer times.'**
  String get pinNotSupported;

  /// No description provided for @groupWidgets.
  ///
  /// In en, this message translates to:
  /// **'Widgets and watch'**
  String get groupWidgets;

  /// No description provided for @markLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark from a link'**
  String get markLinkTitle;

  /// No description provided for @markLinkAsk.
  ///
  /// In en, this message translates to:
  /// **'Another app asked to mark {prayer}, {day} as {status}.'**
  String markLinkAsk(String prayer, String day, String status);

  /// No description provided for @markLinkBad.
  ///
  /// In en, this message translates to:
  /// **'This link isn’t a prayer this app knows.'**
  String get markLinkBad;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @backupSync.
  ///
  /// In en, this message translates to:
  /// **'Backup and sync'**
  String get backupSync;

  /// No description provided for @keepInDrive.
  ///
  /// In en, this message translates to:
  /// **'Keep my record in Google Drive'**
  String get keepInDrive;

  /// No description provided for @keepInDriveOff.
  ///
  /// In en, this message translates to:
  /// **'Off: your record is only on this phone, plus Android’s own backup. Turn on to restore it on a new phone and share it with your tablet.'**
  String get keepInDriveOff;

  /// No description provided for @syncedAt.
  ///
  /// In en, this message translates to:
  /// **'Synced {when}. Your record stays in your own Drive; we never see it.'**
  String syncedAt(String when);

  /// No description provided for @notSyncedYet.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet. Your record stays in your own Drive; we never see it.'**
  String get notSyncedYet;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// No description provided for @syncSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Google asks you to sign in again.'**
  String get syncSignedOut;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'The last sync didn’t finish. It tries again on its own.'**
  String get syncFailed;

  /// No description provided for @signInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get signInAgain;

  /// No description provided for @syncNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Drive sync isn’t set up in this build yet: the app needs its Google sign-in client. Export and automation work.'**
  String get syncNotConfigured;

  /// No description provided for @sharingRecord.
  ///
  /// In en, this message translates to:
  /// **'Sharing this record'**
  String get sharingRecord;

  /// No description provided for @thisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get thisPhone;

  /// No description provided for @deviceSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced {when}'**
  String deviceSynced(String when);

  /// No description provided for @restoreDay.
  ///
  /// In en, this message translates to:
  /// **'Restore a day'**
  String get restoreDay;

  /// No description provided for @restoreDayNote.
  ///
  /// In en, this message translates to:
  /// **'Settings, jamaat rules and reminders as they were at the end of a day, from the last 30'**
  String get restoreDayNote;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Bring back your settings, jamaat rules and reminders as they were at the end of {day}? Prayers you marked stay as they are. Your other devices switch at their next sync.'**
  String restoreConfirm(String day);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoredN.
  ///
  /// In en, this message translates to:
  /// **'{n} settings brought back'**
  String restoredN(String n);

  /// No description provided for @noCopies.
  ///
  /// In en, this message translates to:
  /// **'No daily copies yet. The first is made at the next sync.'**
  String get noCopies;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export as a spreadsheet'**
  String get exportCsv;

  /// No description provided for @exportCsvNote.
  ///
  /// In en, this message translates to:
  /// **'Every prayer and how you prayed it, as CSV'**
  String get exportCsvNote;

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// No description provided for @automationTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect another app'**
  String get automationTitle;

  /// No description provided for @automationNote.
  ///
  /// In en, this message translates to:
  /// **'Lets apps you trust on this phone, like Tasker or Automate, add marks and hear about yours.'**
  String get automationNote;

  /// No description provided for @automationHooks.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get automationHooks;

  /// No description provided for @hookMark.
  ///
  /// In en, this message translates to:
  /// **'Mark a prayer: broadcast app.prayertimes.MARK with key and status'**
  String get hookMark;

  /// No description provided for @hookMarked.
  ///
  /// In en, this message translates to:
  /// **'A prayer was marked here: app.prayertimes.MARKED'**
  String get hookMarked;

  /// No description provided for @hookTimes.
  ///
  /// In en, this message translates to:
  /// **'Today’s times: send app.prayertimes.TIMES, get app.prayertimes.TIMES_RESULT'**
  String get hookTimes;

  /// No description provided for @hookLink.
  ///
  /// In en, this message translates to:
  /// **'Open a prayer to mark: prayertimes://mark?key=2026-10-09/asr&status=jamaat'**
  String get hookLink;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @yourRecord.
  ///
  /// In en, this message translates to:
  /// **'Your record'**
  String get yourRecord;

  /// No description provided for @watchPrayed.
  ///
  /// In en, this message translates to:
  /// **'Prayed'**
  String get watchPrayed;

  /// No description provided for @watchHowDidYouPray.
  ///
  /// In en, this message translates to:
  /// **'How did you pray'**
  String get watchHowDidYouPray;

  /// No description provided for @watchSwipeCancel.
  ///
  /// In en, this message translates to:
  /// **'Swipe right to cancel'**
  String get watchSwipeCancel;

  /// No description provided for @watchMarkMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Mark made up'**
  String get watchMarkMadeUp;

  /// No description provided for @watchSynced.
  ///
  /// In en, this message translates to:
  /// **'Saved on the watch and phone'**
  String get watchSynced;

  /// No description provided for @watchUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get watchUndo;

  /// No description provided for @watchNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get watchNext;

  /// No description provided for @watchAdhanAt.
  ///
  /// In en, this message translates to:
  /// **'adhan {time}'**
  String watchAdhanAt(String time);

  /// No description provided for @watchSilentFrom.
  ///
  /// In en, this message translates to:
  /// **'Silent from {time}'**
  String watchSilentFrom(String time);

  /// No description provided for @watchJamaatIn.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {time} · {minutes}'**
  String watchJamaatIn(String time, String minutes);

  /// No description provided for @watchStartsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts {time} · {minutes}'**
  String watchStartsIn(String time, String minutes);

  /// No description provided for @watchWeekSummary.
  ///
  /// In en, this message translates to:
  /// **'{jamaat} with jamaat, {owed} to make up'**
  String watchWeekSummary(String jamaat, String owed);

  /// No description provided for @watchToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s times'**
  String get watchToday;

  /// No description provided for @watchThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get watchThisWeek;

  /// No description provided for @watchQibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get watchQibla;

  /// No description provided for @watchTurnLeft.
  ///
  /// In en, this message translates to:
  /// **'Turn {deg}° left'**
  String watchTurnLeft(String deg);

  /// No description provided for @watchTurnRight.
  ///
  /// In en, this message translates to:
  /// **'Turn {deg}° right'**
  String watchTurnRight(String deg);

  /// No description provided for @watchFacing.
  ///
  /// In en, this message translates to:
  /// **'Facing the Qibla'**
  String get watchFacing;

  /// No description provided for @watchNoPhone.
  ///
  /// In en, this message translates to:
  /// **'Open Prayer times on your phone once to send the times to the watch.'**
  String get watchNoPhone;

  /// No description provided for @watchNothingOwed.
  ///
  /// In en, this message translates to:
  /// **'Nothing to make up'**
  String get watchNothingOwed;

  /// No description provided for @watchDayLetters.
  ///
  /// In en, this message translates to:
  /// **'S,M,T,W,T,F,S'**
  String get watchDayLetters;

  /// No description provided for @watchSavedHere.
  ///
  /// In en, this message translates to:
  /// **'Saved on the watch; goes to the phone when they connect'**
  String get watchSavedHere;

  /// No description provided for @remindersIntro.
  ///
  /// In en, this message translates to:
  /// **'Your own reminders, timed from a prayer or its jamaat.'**
  String get remindersIntro;

  /// No description provided for @newReminder.
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get newReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get editReminder;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get reminderTitle;

  /// No description provided for @reminderTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Leave for the masjid'**
  String get reminderTitleHint;

  /// No description provided for @timedFrom.
  ///
  /// In en, this message translates to:
  /// **'Timed from'**
  String get timedFrom;

  /// No description provided for @prayerStart.
  ///
  /// In en, this message translates to:
  /// **'Prayer start'**
  String get prayerStart;

  /// No description provided for @minBefore.
  ///
  /// In en, this message translates to:
  /// **'{n} min before'**
  String minBefore(String n);

  /// No description provided for @minAfter.
  ///
  /// In en, this message translates to:
  /// **'{n} min after'**
  String minAfter(String n);

  /// No description provided for @atTheTime.
  ///
  /// In en, this message translates to:
  /// **'At the time'**
  String get atTheTime;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get everyDay;

  /// No description provided for @alertAs.
  ///
  /// In en, this message translates to:
  /// **'Alert as'**
  String get alertAs;

  /// No description provided for @asNotification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get asNotification;

  /// No description provided for @asAlarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get asAlarm;

  /// No description provided for @firesTodayAt.
  ///
  /// In en, this message translates to:
  /// **'Today this fires at {time}.'**
  String firesTodayAt(String time);

  /// No description provided for @firesNextAt.
  ///
  /// In en, this message translates to:
  /// **'Next: {when}.'**
  String firesNextAt(String when);

  /// No description provided for @notToday.
  ///
  /// In en, this message translates to:
  /// **'Not today'**
  String get notToday;

  /// No description provided for @saveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get saveReminder;

  /// No description provided for @deleteReminder.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder'**
  String get deleteReminder;

  /// No description provided for @reminderRule.
  ///
  /// In en, this message translates to:
  /// **'{offset} {anchor} · {days}'**
  String reminderRule(String offset, String anchor, String days);

  /// No description provided for @anchorJamaat.
  ///
  /// In en, this message translates to:
  /// **'{prayer} jamaat'**
  String anchorJamaat(String prayer);

  /// No description provided for @nextReminder.
  ///
  /// In en, this message translates to:
  /// **'Next: {when}'**
  String nextReminder(String when);

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderOff;

  /// No description provided for @nextReminderFooter.
  ///
  /// In en, this message translates to:
  /// **'{title}, {time}'**
  String nextReminderFooter(String title, String time);

  /// No description provided for @channelReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get channelReminders;

  /// No description provided for @islamicDates.
  ///
  /// In en, this message translates to:
  /// **'Islamic dates'**
  String get islamicDates;

  /// No description provided for @islamicSub.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}, {source} dates'**
  String islamicSub(String from, String to, String source);

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterFasts.
  ///
  /// In en, this message translates to:
  /// **'Fasts'**
  String get filterFasts;

  /// No description provided for @filterEids.
  ///
  /// In en, this message translates to:
  /// **'Eids'**
  String get filterEids;

  /// No description provided for @filterNights.
  ///
  /// In en, this message translates to:
  /// **'Nights'**
  String get filterNights;

  /// No description provided for @mondaysThursdays.
  ///
  /// In en, this message translates to:
  /// **'Every Monday and Thursday, and the white days, the 13th to 15th of each month'**
  String get mondaysThursdays;

  /// No description provided for @tagFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get tagFast;

  /// No description provided for @tagHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get tagHoliday;

  /// No description provided for @tagNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get tagNight;

  /// No description provided for @tagNoFasting.
  ///
  /// In en, this message translates to:
  /// **'No fasting'**
  String get tagNoFasting;

  /// No description provided for @tagHajj.
  ///
  /// In en, this message translates to:
  /// **'Hajj'**
  String get tagHajj;

  /// No description provided for @monthBegins.
  ///
  /// In en, this message translates to:
  /// **'Begins {day}'**
  String monthBegins(String day);

  /// No description provided for @evWhiteDays.
  ///
  /// In en, this message translates to:
  /// **'White-day fasts'**
  String get evWhiteDays;

  /// No description provided for @evMiraj.
  ///
  /// In en, this message translates to:
  /// **'Isra and Mi’raj, Shab-e-Miraj'**
  String get evMiraj;

  /// No description provided for @evBarat.
  ///
  /// In en, this message translates to:
  /// **'Shab-e-Barat'**
  String get evBarat;

  /// No description provided for @evRamadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan begins'**
  String get evRamadan;

  /// No description provided for @evQadr.
  ///
  /// In en, this message translates to:
  /// **'Laylat al-Qadr, the odd nights'**
  String get evQadr;

  /// No description provided for @evEidFitr.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Fitr'**
  String get evEidFitr;

  /// No description provided for @evShawwal.
  ///
  /// In en, this message translates to:
  /// **'Six fasts of Shawwal'**
  String get evShawwal;

  /// No description provided for @evFirstTen.
  ///
  /// In en, this message translates to:
  /// **'First ten days of Dhul Hijjah'**
  String get evFirstTen;

  /// No description provided for @evHajj.
  ///
  /// In en, this message translates to:
  /// **'Hajj'**
  String get evHajj;

  /// No description provided for @evArafah.
  ///
  /// In en, this message translates to:
  /// **'Day of Arafah'**
  String get evArafah;

  /// No description provided for @evEidAdha.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Adha'**
  String get evEidAdha;

  /// No description provided for @evTashreeq.
  ///
  /// In en, this message translates to:
  /// **'Days of Tashreeq'**
  String get evTashreeq;

  /// No description provided for @evNewYear.
  ///
  /// In en, this message translates to:
  /// **'Islamic new year'**
  String get evNewYear;

  /// No description provided for @evAshura.
  ///
  /// In en, this message translates to:
  /// **'Ashura'**
  String get evAshura;

  /// No description provided for @evMilad.
  ///
  /// In en, this message translates to:
  /// **'Eid Milad-un-Nabi'**
  String get evMilad;

  /// No description provided for @theNightOf.
  ///
  /// In en, this message translates to:
  /// **'The night of {day}'**
  String theNightOf(String day);

  /// No description provided for @islamicNote.
  ///
  /// In en, this message translates to:
  /// **'Dates after the announced month are expected and confirmed when the Ruet-e-Hilal Committee announces each month. Hajj follows Saudi dates.'**
  String get islamicNote;

  /// No description provided for @allDates.
  ///
  /// In en, this message translates to:
  /// **'All Islamic dates'**
  String get allDates;

  /// No description provided for @nextWhiteDays.
  ///
  /// In en, this message translates to:
  /// **'White-day fasts {range}'**
  String nextWhiteDays(String range);

  /// No description provided for @calGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get calGregorian;

  /// No description provided for @calHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get calHijri;

  /// No description provided for @showTimes.
  ///
  /// In en, this message translates to:
  /// **'Show times'**
  String get showTimes;

  /// No description provided for @prevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prevMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @chosenDay.
  ///
  /// In en, this message translates to:
  /// **'{day}, {hijri}, {rel}'**
  String chosenDay(String day, String hijri, String rel);

  /// No description provided for @todayWord.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get todayWord;

  /// No description provided for @addToCalendar.
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get addToCalendar;

  /// No description provided for @showInCalendar.
  ///
  /// In en, this message translates to:
  /// **'Show prayers in my calendar'**
  String get showInCalendar;

  /// No description provided for @showInCalendarNote.
  ///
  /// In en, this message translates to:
  /// **'14 days ahead, updated when times or rules change'**
  String get showInCalendarNote;

  /// No description provided for @whichCalendar.
  ///
  /// In en, this message translates to:
  /// **'Which calendar'**
  String get whichCalendar;

  /// No description provided for @phoneOnlyCalendar.
  ///
  /// In en, this message translates to:
  /// **'This phone only'**
  String get phoneOnlyCalendar;

  /// No description provided for @phoneOnlyCalendarNote.
  ///
  /// In en, this message translates to:
  /// **'A separate calendar the app creates on this phone. Nothing leaves the phone.'**
  String get phoneOnlyCalendarNote;

  /// No description provided for @googleCalendarNote.
  ///
  /// In en, this message translates to:
  /// **'Shows on the web and your other devices. Tip: make a calendar called Prayer in Google Calendar first.'**
  String get googleCalendarNote;

  /// No description provided for @eventCovers.
  ///
  /// In en, this message translates to:
  /// **'Each event covers'**
  String get eventCovers;

  /// No description provided for @coverSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent window'**
  String get coverSilent;

  /// No description provided for @coverJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat, 15 min'**
  String get coverJamaat;

  /// No description provided for @coverWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole prayer time'**
  String get coverWhole;

  /// No description provided for @showAsBusy.
  ///
  /// In en, this message translates to:
  /// **'Show as busy'**
  String get showAsBusy;

  /// No description provided for @showAsBusyNote.
  ///
  /// In en, this message translates to:
  /// **'So meetings aren’t booked over jamaat'**
  String get showAsBusyNote;

  /// No description provided for @calendarNote.
  ///
  /// In en, this message translates to:
  /// **'Only this phone adds the events, so your tablet won’t add them twice. Turning this off removes every event the app added and nothing else.'**
  String get calendarNote;

  /// No description provided for @calendarDenied.
  ///
  /// In en, this message translates to:
  /// **'Calendar access is off for this app. Allow it in Android settings.'**
  String get calendarDenied;

  /// No description provided for @eventJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {time}'**
  String eventJamaat(String time);

  /// No description provided for @eventSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent {from} to {to}'**
  String eventSilent(String from, String to);

  /// No description provided for @yearSoFar.
  ///
  /// In en, this message translates to:
  /// **'{year} so far'**
  String yearSoFar(String year);

  /// No description provided for @yearShare.
  ///
  /// In en, this message translates to:
  /// **'{pct} on time or with jamaat'**
  String yearShare(String pct);

  /// No description provided for @yearViewMonths.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get yearViewMonths;

  /// No description provided for @yearViewDays.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get yearViewDays;

  /// No description provided for @yearViewPrayers.
  ///
  /// In en, this message translates to:
  /// **'Prayers'**
  String get yearViewPrayers;

  /// No description provided for @withJamaatShare.
  ///
  /// In en, this message translates to:
  /// **'{pct} with jamaat'**
  String withJamaatShare(String pct);

  /// No description provided for @monthStats.
  ///
  /// In en, this message translates to:
  /// **'{month}: {jamaat} with jamaat, {ontime} on time, {late} late, {missed} missed'**
  String monthStats(
    String month,
    String jamaat,
    String ontime,
    String late,
    String missed,
  );

  /// No description provided for @yearNote.
  ///
  /// In en, this message translates to:
  /// **'The view you pick is remembered. Missed prayers you make up move to made up in Week and Month.'**
  String get yearNote;

  /// No description provided for @noDataYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing marked yet this year.'**
  String get noDataYet;

  /// No description provided for @monthlyTimetable.
  ///
  /// In en, this message translates to:
  /// **'Monthly timetable'**
  String get monthlyTimetable;

  /// No description provided for @monthlyTimetableNote.
  ///
  /// In en, this message translates to:
  /// **'Start and jamaat times for every day of a month'**
  String get monthlyTimetableNote;

  /// No description provided for @startTimes.
  ///
  /// In en, this message translates to:
  /// **'Start times'**
  String get startTimes;

  /// No description provided for @jamaatTimes2.
  ///
  /// In en, this message translates to:
  /// **'Jamaat times'**
  String get jamaatTimes2;

  /// No description provided for @timetableNote.
  ///
  /// In en, this message translates to:
  /// **'Fridays show Jumu’ah in the Dhuhr column.'**
  String get timetableNote;

  /// No description provided for @sharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share as PDF'**
  String get sharePdf;

  /// No description provided for @placeAndHijri.
  ///
  /// In en, this message translates to:
  /// **'{place}, {range}'**
  String placeAndHijri(String place, String range);

  /// No description provided for @timetable.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get timetable;

  /// No description provided for @followSystemDark.
  ///
  /// In en, this message translates to:
  /// **'Follow system dark mode'**
  String get followSystemDark;

  /// No description provided for @followSystemDarkNote.
  ///
  /// In en, this message translates to:
  /// **'{light} by day, {dark} when the phone is in dark mode'**
  String followSystemDarkNote(String light, String dark);

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @themeNoteClassic.
  ///
  /// In en, this message translates to:
  /// **'Green-teal header, the default'**
  String get themeNoteClassic;

  /// No description provided for @themeNoteWhite.
  ///
  /// In en, this message translates to:
  /// **'Light, no coloured header'**
  String get themeNoteWhite;

  /// No description provided for @themeNoteDynamic.
  ///
  /// In en, this message translates to:
  /// **'From your wallpaper; sample is moss'**
  String get themeNoteDynamic;

  /// No description provided for @themeNoteNight.
  ///
  /// In en, this message translates to:
  /// **'Dark slate, for evenings'**
  String get themeNoteNight;

  /// No description provided for @themeNoteBlack.
  ///
  /// In en, this message translates to:
  /// **'For OLED screens, never pure black'**
  String get themeNoteBlack;

  /// No description provided for @appearanceNote.
  ///
  /// In en, this message translates to:
  /// **'Widgets use the same theme. The watch always uses Black.'**
  String get appearanceNote;

  /// No description provided for @hadAppBefore.
  ///
  /// In en, this message translates to:
  /// **'Had the app before? Restore from Google Drive'**
  String get hadAppBefore;

  /// No description provided for @restoringFromDrive.
  ///
  /// In en, this message translates to:
  /// **'Restoring from Google Drive…'**
  String get restoringFromDrive;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore from Google Drive. Check your connection and try again.'**
  String get restoreFailed;

  /// No description provided for @restoredDone.
  ///
  /// In en, this message translates to:
  /// **'Your record is back.'**
  String get restoredDone;

  /// No description provided for @masjidTimetableTitle.
  ///
  /// In en, this message translates to:
  /// **'Masjid timetable'**
  String get masjidTimetableTitle;

  /// No description provided for @importTimetable.
  ///
  /// In en, this message translates to:
  /// **'Import timetable'**
  String get importTimetable;

  /// No description provided for @importTimetableNote.
  ///
  /// In en, this message translates to:
  /// **'A CSV with a date column and the five prayers, for example date, fajr, dhuhr, asr, maghrib, isha. Where it has a time it is used instead of the rules.'**
  String get importTimetableNote;

  /// No description provided for @timetableImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {when}, covers {from} to {to}, {n} days'**
  String timetableImported(String when, String from, String to, String n);

  /// No description provided for @timetableRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove timetable'**
  String get timetableRemove;

  /// No description provided for @timetableOk.
  ///
  /// In en, this message translates to:
  /// **'Timetable imported: {n} days.'**
  String timetableOk(String n);

  /// No description provided for @timetableSkipped.
  ///
  /// In en, this message translates to:
  /// **'Timetable imported: {n} days, {skipped} rows skipped.'**
  String timetableSkipped(String n, String skipped);

  /// No description provided for @timetableEmpty.
  ///
  /// In en, this message translates to:
  /// **'That file is empty.'**
  String get timetableEmpty;

  /// No description provided for @timetableNoDate.
  ///
  /// In en, this message translates to:
  /// **'The first row needs a date column.'**
  String get timetableNoDate;

  /// No description provided for @timetableNoPrayers.
  ///
  /// In en, this message translates to:
  /// **'No prayer columns found. Name them fajr, dhuhr, asr, maghrib, isha.'**
  String get timetableNoPrayers;

  /// No description provided for @timetableNoRows.
  ///
  /// In en, this message translates to:
  /// **'No rows had a date and a time.'**
  String get timetableNoRows;

  /// No description provided for @timetableWins.
  ///
  /// In en, this message translates to:
  /// **'Where the masjid timetable has a time it is used instead of this rule.'**
  String get timetableWins;

  /// No description provided for @presetTimetable.
  ///
  /// In en, this message translates to:
  /// **'My masjid publishes a timetable'**
  String get presetTimetable;

  /// No description provided for @presetTimetableNote.
  ///
  /// In en, this message translates to:
  /// **'Import a CSV; the app follows it and uses your rules for days it doesn’t cover'**
  String get presetTimetableNote;

  /// No description provided for @watchSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get watchSettingsTitle;

  /// No description provided for @watchPrayedButton.
  ///
  /// In en, this message translates to:
  /// **'The Prayed button'**
  String get watchPrayedButton;

  /// No description provided for @watchAskHow.
  ///
  /// In en, this message translates to:
  /// **'Ask how I prayed'**
  String get watchAskHow;

  /// No description provided for @watchAskHowNote.
  ///
  /// In en, this message translates to:
  /// **'With jamaat, on time or late. One more tap'**
  String get watchAskHowNote;

  /// No description provided for @watchOneTapTitle.
  ///
  /// In en, this message translates to:
  /// **'One tap, decide by the time'**
  String get watchOneTapTitle;

  /// No description provided for @watchOneTapNote.
  ///
  /// In en, this message translates to:
  /// **'During the silent window it counts as jamaat; otherwise on time, or late once the late time has passed'**
  String get watchOneTapNote;

  /// No description provided for @watchSettingsNote.
  ///
  /// In en, this message translates to:
  /// **'Playing the adhan on the watch and silencing it at jamaat are not offered: the phone does both.'**
  String get watchSettingsNote;

  /// No description provided for @watchAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts on the watch'**
  String get watchAlertsTitle;

  /// No description provided for @watchVibrateAdhan.
  ///
  /// In en, this message translates to:
  /// **'Vibrate at the adhan'**
  String get watchVibrateAdhan;

  /// No description provided for @watchVibrateAdhanNote.
  ///
  /// In en, this message translates to:
  /// **'Three long pulses. Off by default: the watch already mirrors the phone'**
  String get watchVibrateAdhanNote;

  /// No description provided for @watchTapBefore.
  ///
  /// In en, this message translates to:
  /// **'Tap before jamaat'**
  String get watchTapBefore;

  /// No description provided for @watchTapBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'One tap 10 min before, if the prayer is not marked'**
  String get watchTapBeforeNote;

  /// No description provided for @watchChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get watchChange;

  /// No description provided for @watchJamaatInShort.
  ///
  /// In en, this message translates to:
  /// **'Jamaat in {minutes}'**
  String watchJamaatInShort(String minutes);

  /// No description provided for @watchStartsInShort.
  ///
  /// In en, this message translates to:
  /// **'Starts in {minutes}'**
  String watchStartsInShort(String minutes);

  /// No description provided for @watchDayJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat {time}'**
  String watchDayJamaat(String time);

  /// No description provided for @watchDayPreferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred {time}'**
  String watchDayPreferred(String time);

  /// No description provided for @watchDayStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String watchDayStarts(String time);

  /// No description provided for @namesArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get namesArabic;

  /// No description provided for @optDhuhrThird.
  ///
  /// In en, this message translates to:
  /// **'First third of its time'**
  String get optDhuhrThird;

  /// No description provided for @optDhuhrHalf.
  ///
  /// In en, this message translates to:
  /// **'First half of its time'**
  String get optDhuhrHalf;

  /// No description provided for @optDhuhrHourBeforeAsr.
  ///
  /// In en, this message translates to:
  /// **'Until an hour before Asr'**
  String get optDhuhrHourBeforeAsr;

  /// No description provided for @adhanStyleTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan style'**
  String get adhanStyleTitle;

  /// No description provided for @adhanFull.
  ///
  /// In en, this message translates to:
  /// **'Full adhan'**
  String get adhanFull;

  /// No description provided for @adhanFullNote.
  ///
  /// In en, this message translates to:
  /// **'The whole call to prayer; Fajr plays its own'**
  String get adhanFullNote;

  /// No description provided for @adhanHayya.
  ///
  /// In en, this message translates to:
  /// **'Hayya ala-salah, hayya ala-l-falah'**
  String get adhanHayya;

  /// No description provided for @adhanHayyaNote.
  ///
  /// In en, this message translates to:
  /// **'Just the call “come to prayer, come to success”'**
  String get adhanHayyaNote;

  /// No description provided for @adhanTakbeer.
  ///
  /// In en, this message translates to:
  /// **'Takbeer only'**
  String get adhanTakbeer;

  /// No description provided for @adhanTakbeerNote.
  ///
  /// In en, this message translates to:
  /// **'Just the opening Allahu Akbar'**
  String get adhanTakbeerNote;

  /// No description provided for @adhanStyleNote.
  ///
  /// In en, this message translates to:
  /// **'The adhan that comes with the app (Fajr has its own). Choose a sound file below to use your own instead.'**
  String get adhanStyleNote;

  /// No description provided for @actionMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Made up'**
  String get actionMadeUp;

  /// No description provided for @liveStartsAt.
  ///
  /// In en, this message translates to:
  /// **'{prayer} at {time}'**
  String liveStartsAt(String prayer, String time);

  /// No description provided for @livePreferredUntil.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: preferred until {time}'**
  String livePreferredUntil(String prayer, String time);

  /// No description provided for @liveEnded.
  ///
  /// In en, this message translates to:
  /// **'{prayer} time has ended'**
  String liveEnded(String prayer);

  /// No description provided for @liveEndedText.
  ///
  /// In en, this message translates to:
  /// **'Not marked. Mark it made up or missed.'**
  String get liveEndedText;

  /// No description provided for @liveTitle.
  ///
  /// In en, this message translates to:
  /// **'Live notification'**
  String get liveTitle;

  /// No description provided for @liveOnLabel.
  ///
  /// In en, this message translates to:
  /// **'One live notification per prayer'**
  String get liveOnLabel;

  /// No description provided for @liveStartBefore.
  ///
  /// In en, this message translates to:
  /// **'Before the start'**
  String get liveStartBefore;

  /// No description provided for @liveStartAfter.
  ///
  /// In en, this message translates to:
  /// **'After the start and jamaat'**
  String get liveStartAfter;

  /// No description provided for @liveJamaatBefore.
  ///
  /// In en, this message translates to:
  /// **'Before jamaat'**
  String get liveJamaatBefore;

  /// No description provided for @livePreferredBefore.
  ///
  /// In en, this message translates to:
  /// **'Before the preferred time ends'**
  String get livePreferredBefore;

  /// No description provided for @liveEndBefore.
  ///
  /// In en, this message translates to:
  /// **'Before the time ends'**
  String get liveEndBefore;

  /// No description provided for @liveOnNote.
  ///
  /// In en, this message translates to:
  /// **'One notification per prayer, live in the status bar from shortly before the start until the time ends, counting to the start, jamaat, the preferred end and the end. It replaces the Ending soon and Did you pray? notifications and goes once the prayer is marked.'**
  String get liveOnNote;

  /// No description provided for @liveStartBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'Appears {n} min before the start and stays live until the time ends'**
  String liveStartBeforeNote(String n);

  /// No description provided for @liveStartAfterNote.
  ///
  /// In en, this message translates to:
  /// **'Stays live {n} min after the start and after jamaat'**
  String liveStartAfterNote(String n);

  /// No description provided for @liveJamaatBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'{n} min before jamaat: the app colour'**
  String liveJamaatBeforeNote(String n);

  /// No description provided for @livePreferredBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'Beeps {n} min before the preferred time ends'**
  String livePreferredBeforeNote(String n);

  /// No description provided for @liveEndBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'{n} min before the time ends: red, with a beep'**
  String liveEndBeforeNote(String n);

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutApp;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Prayer Times {version}'**
  String aboutVersion(String version);

  /// No description provided for @disclaimers.
  ///
  /// In en, this message translates to:
  /// **'Disclaimers'**
  String get disclaimers;

  /// No description provided for @disclaimerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are calculated from your location and the rules you choose. They are estimates and can differ by a few minutes from your masjid. When in doubt, follow your local masjid or scholars.'**
  String get disclaimerTimes;

  /// No description provided for @disclaimerJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat times are the ones you enter or your masjid’s timetable. The app cannot confirm them.'**
  String get disclaimerJamaat;

  /// No description provided for @disclaimerHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri dates are calculated, or follow Pakistan’s announcements, and can be a day off until the moon is sighted.'**
  String get disclaimerHijri;

  /// No description provided for @disclaimerQibla.
  ///
  /// In en, this message translates to:
  /// **'The Qibla direction relies on your phone’s compass. Keep the phone away from metal and magnets, and calibrate the compass if it drifts.'**
  String get disclaimerQibla;

  /// No description provided for @disclaimerLocation.
  ///
  /// In en, this message translates to:
  /// **'Your location is used only to work out prayer times and the Qibla.'**
  String get disclaimerLocation;

  /// No description provided for @disclaimerRuling.
  ///
  /// In en, this message translates to:
  /// **'This app helps you keep track of your prayers. It is not a religious ruling (fatwa).'**
  String get disclaimerRuling;

  /// No description provided for @credits.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get credits;

  /// No description provided for @creditIcon.
  ///
  /// In en, this message translates to:
  /// **'App icon: “Shah Faisal Masjid” illustration by kreatikar on Pixabay, used under the Pixabay Content License.'**
  String get creditIcon;

  /// No description provided for @silentOn.
  ///
  /// In en, this message translates to:
  /// **'Silenced'**
  String get silentOn;

  /// No description provided for @silentOffForPrayer.
  ///
  /// In en, this message translates to:
  /// **'Not silenced'**
  String get silentOffForPrayer;

  /// No description provided for @silentTimingLine.
  ///
  /// In en, this message translates to:
  /// **'{before} min before jamaat to {after} min after'**
  String silentTimingLine(String before, String after);

  /// No description provided for @silentJumuahLine.
  ///
  /// In en, this message translates to:
  /// **'{before} min before the khutbah to {after} min after the last jamaat'**
  String silentJumuahLine(String before, String after);

  /// No description provided for @silenceThisPrayer.
  ///
  /// In en, this message translates to:
  /// **'Silence the phone for {prayer}'**
  String silenceThisPrayer(String prayer);

  /// No description provided for @silentOwnTiming.
  ///
  /// In en, this message translates to:
  /// **'Its own timing'**
  String get silentOwnTiming;

  /// No description provided for @silentUsesGeneral.
  ///
  /// In en, this message translates to:
  /// **'Uses the general timing: {before} min before, {after} min after'**
  String silentUsesGeneral(String before, String after);

  /// No description provided for @headerShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get headerShowLess;

  /// No description provided for @headerShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get headerShowMore;

  /// No description provided for @toFajr.
  ///
  /// In en, this message translates to:
  /// **'{duration} to Fajr'**
  String toFajr(String duration);

  /// No description provided for @toSunrise.
  ///
  /// In en, this message translates to:
  /// **'{duration} to sunrise'**
  String toSunrise(String duration);

  /// No description provided for @thisMonthsMoon.
  ///
  /// In en, this message translates to:
  /// **'This month’s moon · {month}'**
  String thisMonthsMoon(String month);

  /// No description provided for @whiteDaysNote.
  ///
  /// In en, this message translates to:
  /// **'Shaded: the white days, the 13th to 15th, when many fast.'**
  String get whiteDaysNote;

  /// No description provided for @kindCombined.
  ///
  /// In en, this message translates to:
  /// **'After the earlier prayer’s jamaat'**
  String get kindCombined;

  /// No description provided for @kindCombinedNote.
  ///
  /// In en, this message translates to:
  /// **'Combined prayers: a set time after {prayer} jamaat'**
  String kindCombinedNote(String prayer);

  /// No description provided for @ruleAfterJamaatOf.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after {prayer} jamaat'**
  String ruleAfterJamaatOf(String minutes, String prayer);

  /// No description provided for @optDhuhrShafiAsr.
  ///
  /// In en, this message translates to:
  /// **'Until the one-shadow Asr (Hanafi)'**
  String get optDhuhrShafiAsr;

  /// No description provided for @optDhuhrAsrStart.
  ///
  /// In en, this message translates to:
  /// **'Until Asr starts (Ja’fari, valid until sunset)'**
  String get optDhuhrAsrStart;

  /// No description provided for @methodMwl.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get methodMwl;

  /// No description provided for @methodEgyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian General Authority'**
  String get methodEgyptian;

  /// No description provided for @methodUmmAlQura.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura, Makkah'**
  String get methodUmmAlQura;

  /// No description provided for @methodDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get methodDubai;

  /// No description provided for @methodMoonsighting.
  ///
  /// In en, this message translates to:
  /// **'Moonsighting Committee'**
  String get methodMoonsighting;

  /// No description provided for @methodIsna.
  ///
  /// In en, this message translates to:
  /// **'ISNA, North America'**
  String get methodIsna;

  /// No description provided for @methodKuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get methodKuwait;

  /// No description provided for @methodQatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get methodQatar;

  /// No description provided for @methodSingapore.
  ///
  /// In en, this message translates to:
  /// **'MUIS, Singapore'**
  String get methodSingapore;

  /// No description provided for @methodTehran.
  ///
  /// In en, this message translates to:
  /// **'University of Tehran'**
  String get methodTehran;

  /// No description provided for @methodTurkey.
  ///
  /// In en, this message translates to:
  /// **'Diyanet, Turkey'**
  String get methodTurkey;

  /// No description provided for @fajrAngle.
  ///
  /// In en, this message translates to:
  /// **'Fajr {deg}°'**
  String fajrAngle(String deg);

  /// No description provided for @ishaAngle.
  ///
  /// In en, this message translates to:
  /// **'Isha {deg}°'**
  String ishaAngle(String deg);

  /// No description provided for @ishaAfterSunset.
  ///
  /// In en, this message translates to:
  /// **'Isha {minutes} min after sunset'**
  String ishaAfterSunset(String minutes);

  /// No description provided for @optDawnMethod.
  ///
  /// In en, this message translates to:
  /// **'The calculation method’s angle'**
  String get optDawnMethod;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Full-day streak: 1 day} other{Full-day streak: {n} days}}'**
  String streakDays(int n);

  /// No description provided for @streakShort.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1-day streak} other{{n}-day streak}}'**
  String streakShort(int n);

  /// No description provided for @streakNone.
  ///
  /// In en, this message translates to:
  /// **'No full-day streak yet: pray all five today to start one'**
  String get streakNone;

  /// No description provided for @optDuskMethod.
  ///
  /// In en, this message translates to:
  /// **'The calculation method’s angle'**
  String get optDuskMethod;

  /// No description provided for @optDusk18.
  ///
  /// In en, this message translates to:
  /// **'Dusk at 18° (the white twilight is gone)'**
  String get optDusk18;

  /// No description provided for @optDusk17.
  ///
  /// In en, this message translates to:
  /// **'Dusk at 17°'**
  String get optDusk17;

  /// No description provided for @optDusk15.
  ///
  /// In en, this message translates to:
  /// **'Dusk at 15°'**
  String get optDusk15;

  /// No description provided for @optIsha90.
  ///
  /// In en, this message translates to:
  /// **'90 min after sunset'**
  String get optIsha90;

  /// No description provided for @phaseStartsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {duration}'**
  String phaseStartsIn(String duration);

  /// No description provided for @phasePreferredEndsIn.
  ///
  /// In en, this message translates to:
  /// **'Pref. ends in {duration}'**
  String phasePreferredEndsIn(String duration);

  /// No description provided for @phaseEndsIn.
  ///
  /// In en, this message translates to:
  /// **'Ends in {duration}'**
  String phaseEndsIn(String duration);

  /// No description provided for @goToNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day: {day}'**
  String goToNextDay(String day);

  /// No description provided for @liveNextTitle.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer} at {time}'**
  String liveNextTitle(String prayer, String time);

  /// No description provided for @wSmartStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get wSmartStarts;

  /// No description provided for @wSmartJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get wSmartJamaat;

  /// No description provided for @wSmartPreferred.
  ///
  /// In en, this message translates to:
  /// **'Preferred ends'**
  String get wSmartPreferred;

  /// No description provided for @wSmartEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get wSmartEnds;

  /// No description provided for @wSmartAt.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String wSmartAt(String time);

  /// No description provided for @wStale.
  ///
  /// In en, this message translates to:
  /// **'Open the app to update'**
  String get wStale;

  /// No description provided for @widgetSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart countdown'**
  String get widgetSmart;

  /// No description provided for @widgetSmartNote.
  ///
  /// In en, this message translates to:
  /// **'3 by 2: to the start, jamaat, preferred end and end'**
  String get widgetSmartNote;

  /// No description provided for @wPreferredShort.
  ///
  /// In en, this message translates to:
  /// **'Preferred'**
  String get wPreferredShort;

  /// No description provided for @wChipStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get wChipStart;

  /// No description provided for @wChipJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jmt'**
  String get wChipJamaat;

  /// No description provided for @wChipPreferred.
  ///
  /// In en, this message translates to:
  /// **'Pref'**
  String get wChipPreferred;

  /// No description provided for @wChipEnds.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get wChipEnds;

  /// No description provided for @wNextAt.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer} at {time}'**
  String wNextAt(String prayer, String time);

  /// No description provided for @wPrayedCount.
  ///
  /// In en, this message translates to:
  /// **'{n} of 5 prayed today'**
  String wPrayedCount(String n);

  /// No description provided for @wPrayerStarted.
  ///
  /// In en, this message translates to:
  /// **'{prayer} started'**
  String wPrayerStarted(String prayer);

  /// No description provided for @azanWithoutJamaat.
  ///
  /// In en, this message translates to:
  /// **'Azan at the start with no jamaat time'**
  String get azanWithoutJamaat;

  /// No description provided for @azanWithoutJamaatNote.
  ///
  /// In en, this message translates to:
  /// **'A prayer with no jamaat time plays its azan when it starts. Off, it beeps instead.'**
  String get azanWithoutJamaatNote;

  /// No description provided for @tgtPref.
  ///
  /// In en, this message translates to:
  /// **'Pref. ends'**
  String get tgtPref;

  /// No description provided for @tgtSoon.
  ///
  /// In en, this message translates to:
  /// **'Ending soon'**
  String get tgtSoon;

  /// No description provided for @wChipSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get wChipSoon;

  /// No description provided for @timeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timeStart;

  /// No description provided for @timeJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get timeJamaat;

  /// No description provided for @timePref.
  ///
  /// In en, this message translates to:
  /// **'Pref.'**
  String get timePref;

  /// No description provided for @timeSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get timeSoon;

  /// No description provided for @timeEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get timeEnd;

  /// No description provided for @phaseSoonIn.
  ///
  /// In en, this message translates to:
  /// **'Ending soon in {duration}'**
  String phaseSoonIn(String duration);

  /// No description provided for @kindExpression.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get kindExpression;

  /// No description provided for @kindExpressionNote.
  ///
  /// In en, this message translates to:
  /// **'Your own formula, for example ceil(start, 15) + 15'**
  String get kindExpressionNote;

  /// No description provided for @exprFormula.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get exprFormula;

  /// No description provided for @exprHint.
  ///
  /// In en, this message translates to:
  /// **'ceil(start, 15) + 15'**
  String get exprHint;

  /// No description provided for @exprNoTime.
  ///
  /// In en, this message translates to:
  /// **'This formula gives no time today'**
  String get exprNoTime;

  /// No description provided for @fdTitle.
  ///
  /// In en, this message translates to:
  /// **'Formula guide'**
  String get fdTitle;

  /// No description provided for @fdIntro.
  ///
  /// In en, this message translates to:
  /// **'A formula works out the jamaat time. Times are minutes after midnight, so 13:30 is 810; write at(13, 30) to type a clock time. The next 14 days update as you type.'**
  String get fdIntro;

  /// No description provided for @fdNames.
  ///
  /// In en, this message translates to:
  /// **'Names'**
  String get fdNames;

  /// No description provided for @fdStart.
  ///
  /// In en, this message translates to:
  /// **'This prayer\'s start'**
  String get fdStart;

  /// No description provided for @fdEnd.
  ///
  /// In en, this message translates to:
  /// **'This prayer\'s end'**
  String get fdEnd;

  /// No description provided for @fdPreferredEnd.
  ///
  /// In en, this message translates to:
  /// **'Its preferred end (the end itself where the school has none)'**
  String get fdPreferredEnd;

  /// No description provided for @fdSun.
  ///
  /// In en, this message translates to:
  /// **'Sunrise, sunset and midnight'**
  String get fdSun;

  /// No description provided for @fdLatestStart.
  ///
  /// In en, this message translates to:
  /// **'This prayer\'s latest start this week (for weekly rules)'**
  String get fdLatestStart;

  /// No description provided for @fdWeekday.
  ///
  /// In en, this message translates to:
  /// **'Day of the week, Monday 1 to Sunday 7'**
  String get fdWeekday;

  /// No description provided for @fdFriday.
  ///
  /// In en, this message translates to:
  /// **'1 on Friday, otherwise 0'**
  String get fdFriday;

  /// No description provided for @fdDate.
  ///
  /// In en, this message translates to:
  /// **'Day of the month and month number'**
  String get fdDate;

  /// No description provided for @fdPrayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Each prayer\'s start and end, for example asr_start, isha_end'**
  String get fdPrayerTimes;

  /// No description provided for @fdJamaats.
  ///
  /// In en, this message translates to:
  /// **'An earlier prayer\'s jamaat: fajr_jamaat, dhuhr_jamaat, asr_jamaat, maghrib_jamaat'**
  String get fdJamaats;

  /// No description provided for @fdFunctions.
  ///
  /// In en, this message translates to:
  /// **'Functions'**
  String get fdFunctions;

  /// No description provided for @fdRound.
  ///
  /// In en, this message translates to:
  /// **'Round up, down or to the nearest multiple of step (1 if left out)'**
  String get fdRound;

  /// No description provided for @fdMinMax.
  ///
  /// In en, this message translates to:
  /// **'The smallest, the largest, the size of x, and x kept between low and high'**
  String get fdMinMax;

  /// No description provided for @fdAt.
  ///
  /// In en, this message translates to:
  /// **'A clock time as minutes: at(13, 30) is 810'**
  String get fdAt;

  /// No description provided for @fdOperators.
  ///
  /// In en, this message translates to:
  /// **'Operators'**
  String get fdOperators;

  /// No description provided for @fdMath.
  ///
  /// In en, this message translates to:
  /// **'Add, subtract, multiply, divide; // divides and rounds down; % is the remainder; ** is the power'**
  String get fdMath;

  /// No description provided for @fdCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare, and combine conditions'**
  String get fdCompare;

  /// No description provided for @fdIf.
  ///
  /// In en, this message translates to:
  /// **'One value or another, as in Python'**
  String get fdIf;

  /// No description provided for @fdExamples.
  ///
  /// In en, this message translates to:
  /// **'Examples (tap one to use it)'**
  String get fdExamples;

  /// No description provided for @fdEx1.
  ///
  /// In en, this message translates to:
  /// **'Round the start up to 15 minutes, then add 15'**
  String get fdEx1;

  /// No description provided for @fdEx2.
  ///
  /// In en, this message translates to:
  /// **'An hour before the end, rounded down to 5 (Fajr)'**
  String get fdEx2;

  /// No description provided for @fdEx3.
  ///
  /// In en, this message translates to:
  /// **'Isha 10 minutes after Maghrib\'s jamaat'**
  String get fdEx3;

  /// No description provided for @fdEx4.
  ///
  /// In en, this message translates to:
  /// **'A fixed time on Fridays, a rounded one on other days'**
  String get fdEx4;

  /// No description provided for @fdEx5.
  ///
  /// In en, this message translates to:
  /// **'Weekly: the week\'s latest start rounded down to 5, plus 10'**
  String get fdEx5;

  /// No description provided for @fdNote.
  ///
  /// In en, this message translates to:
  /// **'The limits (never before, never after, at least N min after the adhan) still apply to the result. A formula that fails gives no jamaat time and the editor says why.'**
  String get fdNote;

  /// No description provided for @hapticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptics'**
  String get hapticsTitle;

  /// No description provided for @hapticsNote.
  ///
  /// In en, this message translates to:
  /// **'A short vibration when you tap, switch or mark a prayer. Android\'s own touch feedback setting still applies.'**
  String get hapticsNote;

  /// No description provided for @alertLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert log'**
  String get alertLogTitle;

  /// No description provided for @alertLogLink.
  ///
  /// In en, this message translates to:
  /// **'Alert log'**
  String get alertLogLink;

  /// No description provided for @alertLogIntro.
  ///
  /// In en, this message translates to:
  /// **'For when an alert did not arrive: what is planned next, and what happened to each one that fired.'**
  String get alertLogIntro;

  /// No description provided for @alertLogComing.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get alertLogComing;

  /// No description provided for @alertLogRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently'**
  String get alertLogRecent;

  /// No description provided for @alertLogNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get alertLogNothing;

  /// No description provided for @alertLogRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get alertLogRefresh;

  /// No description provided for @hijriMonthBeganAsk.
  ///
  /// In en, this message translates to:
  /// **'When did {month} begin?'**
  String hijriMonthBeganAsk(String month);

  /// No description provided for @hijriTodayIs.
  ///
  /// In en, this message translates to:
  /// **'Today is {date}'**
  String hijriTodayIs(String date);

  /// No description provided for @hijriTodayWouldBe.
  ///
  /// In en, this message translates to:
  /// **'Today would be {date}'**
  String hijriTodayWouldBe(String date);

  /// No description provided for @hijriConfirmNote.
  ///
  /// In en, this message translates to:
  /// **'The committee\'s announcement for this month isn\'t in the app yet. If you\'ve checked it, confirm the day and the date stops saying expected.'**
  String get hijriConfirmNote;

  /// No description provided for @hijriConfirmDay.
  ///
  /// In en, this message translates to:
  /// **'Confirm {date}'**
  String hijriConfirmDay(String date);

  /// No description provided for @hijriBegan.
  ///
  /// In en, this message translates to:
  /// **'Began {date}'**
  String hijriBegan(String date);

  /// No description provided for @hijriConfirmedByYou.
  ///
  /// In en, this message translates to:
  /// **'Confirmed by you'**
  String get hijriConfirmedByYou;

  /// No description provided for @hijriChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get hijriChange;

  /// No description provided for @hijriNextExpected.
  ///
  /// In en, this message translates to:
  /// **'{month} will say expected again from its 1st until you confirm it or the committee\'s date reaches the app.'**
  String hijriNextExpected(String month);

  /// No description provided for @skyNow.
  ///
  /// In en, this message translates to:
  /// **'Now {time}'**
  String skyNow(String time);

  /// No description provided for @skyBackToNow.
  ///
  /// In en, this message translates to:
  /// **'Back to now, {time}'**
  String skyBackToNow(String time);

  /// No description provided for @moonLit.
  ///
  /// In en, this message translates to:
  /// **'Moon {percent}% lit'**
  String moonLit(String percent);

  /// No description provided for @duhaShort.
  ///
  /// In en, this message translates to:
  /// **'Duha'**
  String get duhaShort;

  /// No description provided for @alertSilentNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t silence the phone for {prayer}'**
  String alertSilentNoAccess(String prayer);

  /// No description provided for @alertSilentNoAccessText.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent needs Do Not Disturb access. Tap to allow it.'**
  String get alertSilentNoAccessText;

  /// No description provided for @silentNeedsAccessShort.
  ///
  /// In en, this message translates to:
  /// **'Needs access'**
  String get silentNeedsAccessShort;

  /// No description provided for @silentNeedsAccessAria.
  ///
  /// In en, this message translates to:
  /// **'Auto-silent can\'t silence the phone: Do Not Disturb access is off. Allow it in Auto-silent'**
  String get silentNeedsAccessAria;

  /// No description provided for @hijriOnline.
  ///
  /// In en, this message translates to:
  /// **'Confirm online'**
  String get hijriOnline;

  /// No description provided for @hijriOnlineNote.
  ///
  /// In en, this message translates to:
  /// **'Reads the date from Daily Jang\'s website, or from a public list of the committee\'s announcements when Jang can\'t be read. If neither works, the date says expected.'**
  String get hijriOnlineNote;

  /// No description provided for @hijriOnlineChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get hijriOnlineChecking;

  /// No description provided for @hijriOnlineCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get hijriOnlineCheckNow;

  /// No description provided for @hijriOnlineNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get hijriOnlineNotYet;

  /// No description provided for @hijriOnlineFromJang.
  ///
  /// In en, this message translates to:
  /// **'Checked {time}: Daily Jang'**
  String hijriOnlineFromJang(String time);

  /// No description provided for @hijriOnlineFromList.
  ///
  /// In en, this message translates to:
  /// **'Checked {time}: the backup list'**
  String hijriOnlineFromList(String time);

  /// No description provided for @hijriOnlineFailed.
  ///
  /// In en, this message translates to:
  /// **'Checked {time}: couldn\'t read Jang or the backup list'**
  String hijriOnlineFailed(String time);

  /// No description provided for @hijriFromJang.
  ///
  /// In en, this message translates to:
  /// **'From Daily Jang'**
  String get hijriFromJang;

  /// No description provided for @hijriFromList.
  ///
  /// In en, this message translates to:
  /// **'From the pakistan-hijri list'**
  String get hijriFromList;

  /// No description provided for @watchTimeHasEnded.
  ///
  /// In en, this message translates to:
  /// **'Time has ended'**
  String get watchTimeHasEnded;

  /// No description provided for @groupUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get groupUpdates;

  /// No description provided for @updateWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get updateWhatsNew;

  /// No description provided for @updateCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for new versions'**
  String get updateCheck;

  /// No description provided for @updateCheckNote.
  ///
  /// In en, this message translates to:
  /// **'Asks GitHub once a day while the app is open. GitHub sees your phone’s internet address, nothing else.'**
  String get updateCheckNote;

  /// No description provided for @updateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckNow;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date, checked {time}'**
  String updateUpToDate(String time);

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach GitHub at {time}'**
  String updateCheckFailed(String time);

  /// No description provided for @updateNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get updateNotChecked;

  /// No description provided for @navMoreUpdate.
  ///
  /// In en, this message translates to:
  /// **'More, a new version is out'**
  String get navMoreUpdate;

  /// No description provided for @watchUpdateIsOut.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is out'**
  String watchUpdateIsOut(String version);

  /// No description provided for @watchUpdateNote.
  ///
  /// In en, this message translates to:
  /// **'Send it from your phone'**
  String get watchUpdateNote;

  /// No description provided for @watchUpdateReady.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ready · Tap to install'**
  String watchUpdateReady(String version);

  /// No description provided for @watchUpdateNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allow installs once with adb (see the app’s README)'**
  String get watchUpdateNotAllowed;

  /// No description provided for @watchUpdateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing… confirm on the next screen'**
  String get watchUpdateInstalling;

  /// No description provided for @updateSending.
  ///
  /// In en, this message translates to:
  /// **'Sending to the watch…'**
  String get updateSending;

  /// No description provided for @updateNoWatch.
  ///
  /// In en, this message translates to:
  /// **'No watch connected. Check Bluetooth and try again'**
  String get updateNoWatch;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t download the watch app. Try again'**
  String get updateDownloadFailed;

  /// No description provided for @updateSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t send it to the watch. Try again'**
  String get updateSendFailed;

  /// No description provided for @aboutWatchVersion.
  ///
  /// In en, this message translates to:
  /// **'watch app {version}'**
  String aboutWatchVersion(String version);

  /// No description provided for @updateBoth.
  ///
  /// In en, this message translates to:
  /// **'Update phone and watch'**
  String get updateBoth;

  /// No description provided for @updatePhone.
  ///
  /// In en, this message translates to:
  /// **'Update the phone app'**
  String get updatePhone;

  /// No description provided for @updateWatch.
  ///
  /// In en, this message translates to:
  /// **'Update the watch app'**
  String get updateWatch;

  /// No description provided for @updatePhoneInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing… Android may ask you to confirm'**
  String get updatePhoneInstalling;

  /// No description provided for @updateNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow Prayer times to install apps, then tap again'**
  String get updateNeedsPermission;

  /// No description provided for @updatePhoneFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update the phone app. Try again'**
  String get updatePhoneFailed;

  /// No description provided for @updateWatchSent.
  ///
  /// In en, this message translates to:
  /// **'Sent. The watch installs it, or asks you to tap its notification'**
  String get updateWatchSent;

  /// No description provided for @updateBanner.
  ///
  /// In en, this message translates to:
  /// **'{action} to {version}'**
  String updateBanner(String version, String action);

  /// No description provided for @updateBrowserFallback.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update in the app. Tap to download it in the browser'**
  String get updateBrowserFallback;

  /// No description provided for @updateWrongSigner.
  ///
  /// In en, this message translates to:
  /// **'This download isn’t signed like the installed app, so it wasn’t installed'**
  String get updateWrongSigner;

  /// No description provided for @updateDownloadingPct.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String updateDownloadingPct(String percent);

  /// No description provided for @updateSendingPct.
  ///
  /// In en, this message translates to:
  /// **'Sending to the watch {percent}%'**
  String updateSendingPct(String percent);

  /// No description provided for @updateWaitingWatch.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the watch to check it…'**
  String get updateWaitingWatch;

  /// No description provided for @updateReadyOnWatch.
  ///
  /// In en, this message translates to:
  /// **'Ready on the watch. It installs it, or asks with a notification'**
  String get updateReadyOnWatch;

  /// No description provided for @updateWatchCurrent.
  ///
  /// In en, this message translates to:
  /// **'The watch already has this version'**
  String get updateWatchCurrent;

  /// No description provided for @statusListTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayers'**
  String get statusListTitle;

  /// No description provided for @statusNoteJamaat.
  ///
  /// In en, this message translates to:
  /// **'Prayed with jamaat.'**
  String get statusNoteJamaat;

  /// No description provided for @statusNoteOnTime.
  ///
  /// In en, this message translates to:
  /// **'Prayed on your own, in time.'**
  String get statusNoteOnTime;

  /// No description provided for @statusNoteLate.
  ///
  /// In en, this message translates to:
  /// **'Prayed after its preferred time, still within its time.'**
  String get statusNoteLate;

  /// No description provided for @statusNoteMissed.
  ///
  /// In en, this message translates to:
  /// **'Not prayed and not made up yet. Tap Made up when you have prayed it.'**
  String get statusNoteMissed;

  /// No description provided for @statusNoteMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Missed, then prayed later (qaza).'**
  String get statusNoteMadeUp;

  /// No description provided for @rangeLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get rangeLast7;

  /// No description provided for @rangeHijriMonth.
  ///
  /// In en, this message translates to:
  /// **'This Hijri month'**
  String get rangeHijriMonth;

  /// No description provided for @rangeLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get rangeLast30;

  /// No description provided for @rangeLast3Months.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get rangeLast3Months;

  /// No description provided for @rangeAllDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get rangeAllDates;

  /// No description provided for @rangeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get rangeCustom;

  /// No description provided for @rangeCustomSub.
  ///
  /// In en, this message translates to:
  /// **'Pick the first and last day'**
  String get rangeCustomSub;

  /// No description provided for @rangeFromDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String rangeFromDate(String date);

  /// No description provided for @rangeSinceStarted.
  ///
  /// In en, this message translates to:
  /// **'Since you started marking, {date}'**
  String rangeSinceStarted(String date);

  /// No description provided for @dateRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRangeTitle;

  /// No description provided for @allPrayers.
  ///
  /// In en, this message translates to:
  /// **'All prayers'**
  String get allPrayers;

  /// No description provided for @prayersTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayers'**
  String get prayersTitle;

  /// No description provided for @prayersAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get prayersAll;

  /// No description provided for @prayersShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 prayer} other{Show {count} prayers}}'**
  String prayersShow(int count);

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortTitle;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortOldest;

  /// No description provided for @groupTitle.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get groupTitle;

  /// No description provided for @groupDate.
  ///
  /// In en, this message translates to:
  /// **'By date'**
  String get groupDate;

  /// No description provided for @groupPrayer.
  ///
  /// In en, this message translates to:
  /// **'By prayer'**
  String get groupPrayer;

  /// No description provided for @listEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get listEmptyTitle;

  /// No description provided for @listEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'No prayers with this status in this range. Open All dates to look further back.'**
  String get listEmptyBody;

  /// No description provided for @listMoreBefore.
  ///
  /// In en, this message translates to:
  /// **'{count} more before {date}'**
  String listMoreBefore(int count, String date);

  /// No description provided for @madeUpDone.
  ///
  /// In en, this message translates to:
  /// **'{prayer}, {day} marked made up'**
  String madeUpDone(String prayer, String day);

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @statusCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {status}'**
  String statusCount(int count, String status);

  /// No description provided for @endedAt.
  ///
  /// In en, this message translates to:
  /// **'ended {time}'**
  String endedAt(String time);

  /// No description provided for @missedBadgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Missed badge'**
  String get missedBadgeTitle;

  /// No description provided for @missedBadgeNote.
  ///
  /// In en, this message translates to:
  /// **'How far back the Calendar tab, the watch and the list count prayers to make up.'**
  String get missedBadgeNote;

  /// No description provided for @missedBadgeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get missedBadgeOff;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
    case 'ur':
      return LUr();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
