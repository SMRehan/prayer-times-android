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

  @override
  String alertTimeFor(Object prayer) {
    return '$prayer کا وقت';
  }

  @override
  String alertStartedAt(Object prayer, Object time) {
    return '$prayer، $time';
  }

  @override
  String alertJamaatAtIn(Object time, Object duration) {
    return 'جماعت $time · $duration میں';
  }

  @override
  String alertHeadsUpTitle(Object prayer, Object duration) {
    return '$prayer کی جماعت $duration میں';
  }

  @override
  String alertHeadsUpText(Object jamaat, Object from, Object to) {
    return 'جماعت $jamaat۔ فون $from تا $to خاموش رہے گا؛ ستارہ والے رابطے پھر بھی بجیں گے۔';
  }

  @override
  String alertHeadsUpTextNoSilent(Object jamaat) {
    return 'جماعت $jamaat۔';
  }

  @override
  String alertKhutbahTitle(Object duration) {
    return 'جمعہ کا خطبہ $duration میں';
  }

  @override
  String alertKhutbahText(Object khutbah, Object jamaat) {
    return 'خطبہ $khutbah، جماعت $jamaat۔';
  }

  @override
  String alertSilentFor(Object prayer, Object from, Object to) {
    return '$prayer کی جماعت کے لیے خاموش، $from تا $to';
  }

  @override
  String alertDidYouPray(Object prayer) {
    return 'کیا آپ نے $prayer پڑھ لی؟';
  }

  @override
  String alertDidYouPrayText(Object preferred, Object prayer, Object end) {
    return 'آواز واپس آ گئی۔ افضل وقت $preferred تک؛ $prayer $end پر ختم۔';
  }

  @override
  String alertDidYouPrayTextNoPref(Object prayer, Object end) {
    return 'آواز واپس آ گئی۔ $prayer $end پر ختم۔';
  }

  @override
  String alertEndingSoon(Object prayer) {
    return '$prayer کا وقت ختم ہونے کو ہے';
  }

  @override
  String alertEndingSoonText(Object time) {
    return 'ابھی نشان نہیں لگا۔ $time کے بعد قضا شمار ہو گی۔';
  }

  @override
  String barJamaatTitle(Object prayer, Object time) {
    return '$prayer کی جماعت $time';
  }

  @override
  String barJamaatText(Object jamaat, Object from, Object to) {
    return 'جماعت $jamaat۔ خاموش $from تا $to۔';
  }

  @override
  String barNowTitle(Object prayer) {
    return '$prayer کا وقت';
  }

  @override
  String barNowText(Object preferred, Object end) {
    return 'افضل وقت $preferred تک۔ ختم $end۔';
  }

  @override
  String barNowTextNoPref(Object end) {
    return 'ختم $end۔';
  }

  @override
  String barDisliked(Object prayer) {
    return '$prayer، افضل وقت گزر گیا';
  }

  @override
  String barNotMarkedEnds(Object prayer, Object end) {
    return 'ابھی نشان نہیں لگا۔ $prayer $end پر ختم۔';
  }

  @override
  String barNext(Object prayer, Object time) {
    return 'اگلی: $prayer $time';
  }

  @override
  String barMarked(Object prayer, Object status, Object jamaat) {
    return '$prayer: $status۔ جماعت $jamaat۔';
  }

  @override
  String barMarkedNoJamaat(Object prayer, Object status) {
    return '$prayer: $status۔';
  }

  @override
  String get chipToJamaat => 'جماعت تک';

  @override
  String chipEnds(Object prayer) {
    return '$prayer ختم';
  }

  @override
  String chipTo(Object prayer) {
    return '$prayer تک';
  }

  @override
  String get adhanPlaying => 'اذان ہو رہی ہے';

  @override
  String get flipHint => 'یا روکنے کے لیے فون الٹا رکھ دیں';

  @override
  String get actionSnooze => '5 منٹ بعد';

  @override
  String get actionSkipSilence => 'آج خاموشی نہیں';

  @override
  String get actionWithJamaat => 'جماعت کے ساتھ';

  @override
  String get actionOnTime => 'وقت پر';

  @override
  String get actionNotYet => 'ابھی نہیں';

  @override
  String get actionPrayed => 'پڑھ لی';

  @override
  String get actionPrayedLate => 'دیر سے پڑھی';

  @override
  String get actionStop => 'اذان بند کریں';

  @override
  String get actionAlreadyPrayed => 'پڑھ چکا ہوں';

  @override
  String get actionQibla => 'قبلہ';

  @override
  String get actionOpenToday => 'آج کھولیں';

  @override
  String get statusJamaat => 'جماعت کے ساتھ';

  @override
  String get statusOnTime => 'وقت پر';

  @override
  String get statusLate => 'دیر سے';

  @override
  String get statusMissed => 'چھوٹ گئی';

  @override
  String get statusMadeUp => 'قضا ادا کی';

  @override
  String get channelAdhan => 'اذان';

  @override
  String get channelHeadsUp => 'جماعت کی یاد دہانی';

  @override
  String get channelPrompts => 'کیا پڑھ لی اور وقت ختم';

  @override
  String get channelBar => 'نماز کی اطلاع';

  @override
  String get channelSilent => 'خودکار خاموشی';
}
