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
