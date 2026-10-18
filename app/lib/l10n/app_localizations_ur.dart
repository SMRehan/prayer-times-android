// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class LUr extends L {
  LUr([String locale = 'ur']) : super(locale);

  @override
  String get navLabel => 'مرکزی';

  @override
  String get tabToday => 'آج';

  @override
  String get tabQibla => 'قبلہ';

  @override
  String get tabCalendar => 'کیلنڈر';

  @override
  String get tabReminders => 'یاد دہانی';

  @override
  String get tabMore => 'مزید';

  @override
  String calendarOwed(int count) {
    return 'کیلنڈر، $count قضا';
  }

  @override
  String get currentPrayer => 'موجودہ نماز';

  @override
  String get nextPrayer => 'اگلی نماز';

  @override
  String get todaysTimes => 'آج کے اوقات';

  @override
  String started(String time) {
    return 'شروع $time';
  }

  @override
  String starts(String time) {
    return 'شروع $time';
  }

  @override
  String get jamaat => 'جماعت';

  @override
  String jamaatIn(String duration) {
    return 'جماعت $duration میں';
  }

  @override
  String get jamaatNow => 'جماعت اب';

  @override
  String jamaatWas(String time) {
    return 'جماعت $time پر ہو چکی';
  }

  @override
  String minutes(int m) {
    return '$m منٹ';
  }

  @override
  String hoursMinutes(int h, int m) {
    return '$h گھنٹے $m منٹ';
  }

  @override
  String get adhanOn => 'اذان آن';

  @override
  String get adhanOff => 'اذان بند';

  @override
  String get adhanOnShort => 'آن';

  @override
  String get adhanOffShort => 'بند';

  @override
  String get adhanOnAria => 'اذان آن ہے۔ اطلاعات میں بدلیں';

  @override
  String get adhanOffAria => 'اذان بند ہے۔ اطلاعات میں بدلیں';

  @override
  String silentWindow(String from, String to) {
    return 'خاموش $from تا $to';
  }

  @override
  String silentWindowShort(String from, String to) {
    return '$from تا $to';
  }

  @override
  String get silentOff => 'خاموشی بند';

  @override
  String silentOnAria(String from, String to) {
    return 'خودکار خاموشی آن، $from تا $to';
  }

  @override
  String get silentOffAria => 'خودکار خاموشی بند';

  @override
  String markPrayed(String prayer) {
    return '$prayer ادا کر لی';
  }

  @override
  String markedJamaat(String prayer) {
    return '$prayer باجماعت۔ ستائیس گنا ثواب';
  }

  @override
  String markedOnTime(String prayer) {
    return '$prayer وقت پر ادا کی';
  }

  @override
  String markedLate(String prayer) {
    return '$prayer تاخیر سے';
  }

  @override
  String undoMark(String prayer) {
    return '$prayer واپس لیں';
  }

  @override
  String get colPrayer => 'نماز';

  @override
  String get colStart => 'آغاز';

  @override
  String get colJamaat => 'جماعت';

  @override
  String get colEnds => 'ختم';

  @override
  String get colPreferred => 'افضل';

  @override
  String get tomorrow => 'کل';

  @override
  String get preferredUntil => 'افضل وقت';

  @override
  String get onTimeUntil => 'وقت پر';

  @override
  String get ends => 'ختم';

  @override
  String endsAt(String time) {
    return 'ختم $time';
  }

  @override
  String preferredUntilAt(String time) {
    return 'افضل وقت $time تک';
  }

  @override
  String jamaatAt(String time) {
    return 'جماعت $time';
  }

  @override
  String dislikedEndsIn(String duration) {
    return 'مکروہ، ختم $duration میں';
  }

  @override
  String endingSoon(String duration) {
    return 'وقت ختم ہونے کو، $duration باقی';
  }

  @override
  String phaseAria(String prayer, String pref, String end) {
    return '$prayer افضل وقت $pref تک، ختم $end';
  }

  @override
  String phaseAriaNoPref(String prayer, String end) {
    return '$prayer ختم $end';
  }

  @override
  String toSunset(String duration) {
    return 'غروب میں $duration';
  }

  @override
  String get sunsetNow => 'اب غروب';

  @override
  String get afterSunset => 'غروب کے بعد';

  @override
  String get sunAndMoon => 'سورج اور چاند';

  @override
  String get prevDay => 'پچھلا دن';

  @override
  String get nextDay => 'اگلا دن';

  @override
  String get pickDate => 'تاریخ چنیں';

  @override
  String get backToday => 'آج';

  @override
  String inDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دن بعد',
      one: 'کل',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دن پہلے',
      one: 'کل گزشتہ',
    );
    return '$_temp0';
  }

  @override
  String expected(String date) {
    return '$date، متوقع';
  }

  @override
  String get noReminders => 'ابھی کوئی یاد دہانی نہیں';

  @override
  String get allReminders => 'سب';

  @override
  String chooseCity(String city) {
    return '$city۔ مقام بدلیں';
  }

  @override
  String comingIn(int n) {
    return 'مرحلہ $n میں';
  }

  @override
  String get appearance => 'ظاہری شکل';

  @override
  String get theme => 'تھیم';

  @override
  String get prayerTimeRules => 'نماز کے اوقات کے اصول';

  @override
  String get school => 'مسلک';

  @override
  String get prayerNames => 'نمازوں کے نام';

  @override
  String get namesUrdu => 'اردو';

  @override
  String get namesEnglish => 'انگریزی';

  @override
  String get interface => 'زبان';

  @override
  String get themeClassic => 'کلاسک';

  @override
  String get themeWhite => 'سفید';

  @override
  String get themeDynamic => 'ڈائنامک';

  @override
  String get themeNight => 'رات';

  @override
  String get themeBlack => 'سیاہ';

  @override
  String get schoolHanafi => 'حنفی';

  @override
  String get schoolShafii => 'شافعی';

  @override
  String get schoolMaliki => 'مالکی';

  @override
  String get schoolHanbali => 'حنبلی';

  @override
  String get schoolJafari => 'جعفری';

  @override
  String qiblaEmpty(String city, String bearing) {
    return 'قطب نما مرحلہ 5 میں۔ $city سے قبلہ: شمال سے $bearing°';
  }

  @override
  String get calendarEmpty => 'آج پر نماز درج کریں، یہاں نظر آئے گی۔';

  @override
  String get remindersEmpty =>
      'کسی نماز سے جڑی یاد دہانی شامل کریں، جیسے جماعت سے 10 منٹ پہلے نکلنا۔';
}
