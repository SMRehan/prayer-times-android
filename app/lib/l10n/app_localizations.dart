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
  /// **'Snooze 5 min'**
  String get actionSnooze;

  /// No description provided for @actionSkipSilence.
  ///
  /// In en, this message translates to:
  /// **'Skip silence today'**
  String get actionSkipSilence;

  /// No description provided for @actionWithJamaat.
  ///
  /// In en, this message translates to:
  /// **'With jamaat'**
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
  /// **'Prayed late'**
  String get actionPrayedLate;

  /// No description provided for @actionStop.
  ///
  /// In en, this message translates to:
  /// **'Stop adhan'**
  String get actionStop;

  /// No description provided for @actionAlreadyPrayed.
  ///
  /// In en, this message translates to:
  /// **'Already prayed'**
  String get actionAlreadyPrayed;

  /// No description provided for @actionQibla.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get actionQibla;

  /// No description provided for @actionOpenToday.
  ///
  /// In en, this message translates to:
  /// **'Open Today'**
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
