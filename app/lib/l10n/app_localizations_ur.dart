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
  String get actionSkipSilence => 'خاموشی نہیں';

  @override
  String get actionWithJamaat => 'جماعت';

  @override
  String get actionOnTime => 'وقت پر';

  @override
  String get actionNotYet => 'ابھی نہیں';

  @override
  String get actionPrayed => 'پڑھ لی';

  @override
  String get actionPrayedLate => 'دیر سے';

  @override
  String get actionStop => 'بند';

  @override
  String get actionAlreadyPrayed => 'پڑھ لی';

  @override
  String get actionQibla => 'قبلہ';

  @override
  String get actionOpenToday => 'آج';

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

  @override
  String get notifications => 'اطلاعات';

  @override
  String get autoSilent => 'خودکار خاموشی';

  @override
  String get adhanAndAlerts => 'اذان اور اطلاعات';

  @override
  String get adhanAndAlertsNote => 'ہر نماز کے وقت پر، اور جماعت سے پہلے';

  @override
  String get eachPrayer => 'ہر نماز';

  @override
  String get typeAdhan => 'اذان';

  @override
  String get typeBeep => 'بیپ';

  @override
  String get typeVibrate => 'تھرتھراہٹ';

  @override
  String get typeSilent => 'خاموش';

  @override
  String get phoneAlarmSound => 'ایپ کی اذان';

  @override
  String headsUpBefore(String n) {
    return 'جماعت سے $n منٹ پہلے یاد دہانی';
  }

  @override
  String headsUpBeforeKhutbah(String n) {
    return 'خطبے سے $n منٹ پہلے یاد دہانی';
  }

  @override
  String get headsUpNone => 'کوئی یاد دہانی نہیں';

  @override
  String get playAs => 'اذان اور اطلاعات کس طرح چلیں';

  @override
  String get streamAlarm => 'الارم';

  @override
  String get streamAlarmVolume => 'الارم کی آواز';

  @override
  String get streamAlarmNote =>
      'فون خاموش یا تھرتھراہٹ پر ہو تب بھی بجے، الارم کی طرح۔ بند کرنے کے لیے سوائپ کریں یا فون الٹا رکھیں۔';

  @override
  String get streamNotification => 'اطلاع';

  @override
  String get streamNotificationVolume => 'اطلاع کی آواز';

  @override
  String get streamNotificationNote =>
      'رنگر کے مطابق: فون خاموش یا تھرتھراہٹ پر ہو تو آواز نہیں، پیغام کی طرح۔';

  @override
  String get streamMedia => 'موسیقی';

  @override
  String get streamMediaVolume => 'میڈیا کی آواز';

  @override
  String get streamMediaNote =>
      'موسیقی کی طرح: ہیڈفون، بلوٹوتھ یا گاڑی میں، اور جو آپ سن رہے ہیں اسے روک دے۔';

  @override
  String get fajrAsAlarm => 'فجر ہمیشہ الارم کی طرح';

  @override
  String get fajrAsAlarmNote => 'تاکہ اوپر جو بھی چنیں، یہ آپ کو جگا سکے';

  @override
  String get fullScreen => 'نماز کے وقت پوری اسکرین';

  @override
  String get fullScreenNote => 'لاک اسکرین کے اوپر، الارم کی طرح';

  @override
  String get endingSoonToggle => 'وقت ختم ہونے والا ہے';

  @override
  String get endingSoonNote => 'نماز کے قضا ہونے سے پہلے، اگر نشان نہ لگایا ہو';

  @override
  String get flipToStop => 'اذان بند کرنے کے لیے فون الٹا کریں';

  @override
  String get flipToStopNote => 'فون کو منہ کے بل رکھیں';

  @override
  String get keepNotification => 'نماز کی اطلاع رکھیں';

  @override
  String get keepNotificationNote => 'اگلی نماز اسٹیٹس بار میں رہے';

  @override
  String get didYouPrayToggle => 'کیا نماز پڑھ لی؟';

  @override
  String get didYouPrayNote => 'خاموشی کے بعد، اگر نشان نہ لگایا ہو';

  @override
  String soundFor(String prayer) {
    return '$prayer کی آواز';
  }

  @override
  String get sound => 'آواز';

  @override
  String get playSound => 'سنیں';

  @override
  String get stopSound => 'روکیں';

  @override
  String get chooseSoundFile => 'آواز کی فائل چنیں';

  @override
  String get useAlarmSound => 'فون کے الارم کی آواز استعمال کریں';

  @override
  String get headsUp => 'یاد دہانی';

  @override
  String get beforeJamaat => 'جماعت سے پہلے';

  @override
  String get beforeKhutbah => 'خطبے سے پہلے';

  @override
  String get offLabel => 'بند';

  @override
  String minutesShort(String n) {
    return '$n منٹ';
  }

  @override
  String get playTest => 'ابھی آزمائیں';

  @override
  String get decrease => 'کم';

  @override
  String get increase => 'زیادہ';

  @override
  String get silenceForJamaat => 'جماعت کے لیے خاموشی';

  @override
  String get silenceForJamaatNote => 'ہر جماعت کے وقت سے، نماز کے شروع سے نہیں';

  @override
  String get todayHeading => 'آج';

  @override
  String get silentDone => 'ہو گیا';

  @override
  String get silentLater => 'بعد میں';

  @override
  String get silentNow => 'ابھی';

  @override
  String silentInMin(String duration) {
    return '$duration میں';
  }

  @override
  String get silentStart => 'شروع';

  @override
  String silentStartNote(String n) {
    return 'جماعت سے $n منٹ پہلے، اذان سے پہلے کبھی نہیں';
  }

  @override
  String get silentStay => 'خاموش رہیں';

  @override
  String silentStayNote(String n) {
    return 'جماعت کے $n منٹ بعد تک';
  }

  @override
  String get silentJumuahBefore => 'جمعہ، خطبے سے پہلے';

  @override
  String get silentJumuahAfter => 'جمعہ، آخری جماعت کے بعد';

  @override
  String get silentMode => 'طریقہ';

  @override
  String get modeDnd => 'ڈسٹرب نہ کریں';

  @override
  String get modeVibrate => 'تھرتھراہٹ';

  @override
  String get modeSilent => 'خاموش';

  @override
  String get dndAllowed =>
      'ڈسٹرب نہ کریں کی اجازت ہے۔ اذان اور آپ کے الارم ہمیشہ بجیں گے۔';

  @override
  String get dndNeeded => 'خودکار خاموشی کے لیے ڈسٹرب نہ کریں کی اجازت چاہیے۔';

  @override
  String get allow => 'اجازت دیں';

  @override
  String get allowed => 'اجازت ہے';

  @override
  String get reliability => 'اطلاعات نہیں آ رہیں؟';

  @override
  String get permNotifications => 'اطلاعات';

  @override
  String get permExactAlarms => 'ٹھیک وقت پر الارم';

  @override
  String get permBattery => 'بیٹری: بغیر پابندی';

  @override
  String get permFullScreen => 'پوری اسکرین اطلاعات';

  @override
  String get permDnd => 'ڈسٹرب نہ کریں کی اجازت';

  @override
  String nextAlertAt(String time) {
    return 'اگلی اطلاع $time';
  }

  @override
  String get noAlertsPlanned => 'کوئی اطلاع طے نہیں';

  @override
  String get timing => 'اوقات';

  @override
  String howDidYouPray(String prayer) {
    return '$prayer کیسے پڑھی؟';
  }

  @override
  String markSheetWhen(String day, String start, String end) {
    return '$day، $start تا $end';
  }

  @override
  String get removeMark => 'نشان ہٹائیں';

  @override
  String markedMadeUp(String prayer) {
    return '$prayer قضا ادا کی';
  }

  @override
  String markedMissed(String prayer) {
    return '$prayer چھوٹ گئی';
  }

  @override
  String markedRemoved(String prayer) {
    return '$prayer کا نشان ہٹا دیا';
  }

  @override
  String get choiceJamaatNote => 'ستائیس گنا ثواب';

  @override
  String get choiceLateNote => 'پسندیدہ وقت کے بعد، وقت کے اندر';

  @override
  String get choiceMadeUpNote => 'وقت ختم ہونے کے بعد پڑھی';

  @override
  String get choiceMissedNote => 'ابھی نہیں پڑھی۔ قضا کی فہرست میں شامل';

  @override
  String get cancel => 'منسوخ';

  @override
  String get tabWeek => 'ہفتہ';

  @override
  String get tabMonth => 'مہینہ';

  @override
  String get tabYear => 'سال';

  @override
  String rangeTo(String from, String to) {
    return '$from تا $to';
  }

  @override
  String get weekHint =>
      'نماز پر ٹیپ کر کے بتائیں کیسے پڑھی، یا تاریخ پر ٹیپ کر کے وہ دن کھولیں۔ جمعہ کو دوسرا خانہ جمعہ کی نماز ہے۔';

  @override
  String get dayToday => 'آج';

  @override
  String get zeroDayNote =>
      'کوئی نماز ادا شدہ نہیں۔ جو پڑھی اس پر نشان لگائیں، یا باقی قضا میں ڈالیں۔';

  @override
  String get addRestToMakeUp => 'باقی قضا میں ڈالیں';

  @override
  String get openOnToday => 'آج کی اسکرین پر کھولیں';

  @override
  String get yearHint =>
      'ہر خانہ ایک دن ہے۔ گہرا رنگ یعنی زیادہ نمازیں؛ سرخ یعنی کوئی نہیں۔';

  @override
  String get makeUpTitle => 'قضا';

  @override
  String get madeUpAction => 'ادا کر لی';

  @override
  String get madeUpRecently => 'حال ہی میں ادا کی';

  @override
  String get makeUpNote =>
      'ادا کی گئی قضا آپ کے ریکارڈ میں قضا کے طور پر رہتی ہے، ہر جڑے آلے پر۔';

  @override
  String get makeUpEmpty => 'کوئی قضا باقی نہیں۔';

  @override
  String prayerOnDay(String prayer, String day) {
    return '$prayer، $day';
  }

  @override
  String get notYetMarked => 'نشان نہیں';

  @override
  String get laterToday => 'بعد میں';

  @override
  String owedLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نمازیں قضا',
      one: '1 نماز قضا',
    );
    return '$_temp0';
  }

  @override
  String owedOldestFirst(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نمازیں',
      one: '1 نماز',
    );
    return '$_temp0، پہلے پرانی';
  }

  @override
  String monthSummary(int prayed, int total, int jamaat) {
    return '$total میں سے $prayed ادا، $jamaat جماعت سے';
  }

  @override
  String get schoolSetsEvery => 'مسلک (ہر اصول اسی سے؛ نئے صارف حنفی سے شروع)';

  @override
  String get schoolNoteHanafi => 'عصر دو مثل پر؛ مغرب عشاء تک';

  @override
  String get schoolNoteShafii => 'عصر ایک مثل پر؛ مغرب شفق احمر تک';

  @override
  String get schoolNoteMaliki => 'عصر ایک مثل پر؛ مغرب کا مختصر پسندیدہ وقت';

  @override
  String get schoolNoteHanbali => 'عصر ایک مثل پر؛ مغرب شفق احمر تک';

  @override
  String get schoolNoteJafari => 'مغرب مشرقی سرخی ختم ہونے پر؛ نصف شب تک';

  @override
  String todayWith(String city, String school) {
    return 'آج $city میں، $school';
  }

  @override
  String get lateAfterLabel => 'تاخیر شمار ہو';

  @override
  String get lateEndOfTime => 'نماز کا وقت ختم ہونے کے بعد';

  @override
  String get lateEndOfPreferred => 'پسندیدہ وقت ختم ہونے کے بعد';

  @override
  String get lateWarn =>
      'اس ترتیب میں تاخیر کبھی نہیں ہو گی: وقت کے بعد نماز قضا ہے۔';

  @override
  String get methodLabel => 'حساب کا طریقہ';

  @override
  String get methodKarachi => 'جامعہ علوم اسلامیہ، کراچی (18°، 18°)';

  @override
  String get methodJafari => 'جعفری، لیوا انسٹیٹیوٹ، قم (16°، 14°)';

  @override
  String get rulesEachPrayer => 'ہر نماز کے اصول';

  @override
  String get allOnDefault => 'سب مسلک کے مطابق';

  @override
  String nChanged(String n) {
    return '$n تبدیل';
  }

  @override
  String rulesIntro(String school) {
    return 'مسلک: $school۔ صرف وہی بدلیں جو آپ کی مسجد مختلف کرتی ہے۔';
  }

  @override
  String schoolDefault(String value) {
    return 'مسلک کے مطابق ($value)';
  }

  @override
  String get tagSchool => 'مسلک';

  @override
  String get tagChanged => 'تبدیل';

  @override
  String get ruleStartsAt => 'شروع';

  @override
  String get rulePreferredUntil => 'پسندیدہ وقت';

  @override
  String get ruleEndsAt => 'ختم';

  @override
  String get rulesPhaseNote =>
      'پسندیدہ وقت کے بعد نماز ختم ہونے تک مکروہ ہے؛ آج کی اسکرین پر یہ حصہ زرد ہے۔ تاخیر سے پہلے کا آخری وقت سرخ ہے۔';

  @override
  String get optDawn18 => 'صبح صادق، سورج 18° نیچے';

  @override
  String get optDawn15 => 'صبح صادق، سورج 15° نیچے';

  @override
  String get optDawn19_5 => 'صبح صادق، سورج 19.5° نیچے';

  @override
  String get optLightSpreads => 'روشنی پھیلنے تک، طلوع سے تقریباً 30 منٹ پہلے';

  @override
  String get optNoPreferred => 'کوئی پسندیدہ حد نہیں';

  @override
  String get optTransit => 'زوال کے بعد';

  @override
  String get optPlus3 => 'احتیاطاً 3 منٹ بعد';

  @override
  String get optPlus5 => 'احتیاطاً 5 منٹ بعد';

  @override
  String get optOneShadow => 'ایک مثل';

  @override
  String get optTwoShadows => 'دو مثل';

  @override
  String get optSunYellow => 'سورج زرد ہونے تک، غروب سے تقریباً 20 منٹ پہلے';

  @override
  String get optShadowTwice => 'سایہ دو مثل';

  @override
  String get optSunset => 'غروب';

  @override
  String get optEasternRedness => 'مشرقی سرخی ختم';

  @override
  String get optIshaStarts => 'عشاء شروع';

  @override
  String get optRed15 => 'شفق احمر ختم، 15°';

  @override
  String get optRed12 => 'شفق احمر ختم، 12° (احتیاط)';

  @override
  String get optMidnight => 'نصف شب';

  @override
  String get optStarsAppear => 'ستارے نکلنے تک، غروب سے تقریباً 35 منٹ بعد';

  @override
  String get optShortWindow => 'مختصر وقت، غروب سے تقریباً 25 منٹ بعد';

  @override
  String get optFajr => 'فجر';

  @override
  String get optFirstThird => 'رات کا پہلا تہائی';

  @override
  String get ruleFajrEndsSunrise => 'طلوع';

  @override
  String get ruleDhuhrEndsAsr => 'عصر شروع (نیچے عصر کا اصول)';

  @override
  String get ruleAsrEndsSunset => 'غروب';

  @override
  String get jamaatTimes => 'جماعت کے اوقات';

  @override
  String get masjidName => 'مسجد کا نام';

  @override
  String get masjidNameHint => 'مثلاً مسجد طوبیٰ';

  @override
  String get jamaatIntro =>
      'اوقات انہی اصولوں سے بنتے ہیں۔ وقت بدلے تو یاد دہانی اور خاموشی بھی بدلتی ہے۔';

  @override
  String get noJamaat => 'جماعت کا وقت نہیں';

  @override
  String ruleFixedAt(String time) {
    return '$time پر مقرر';
  }

  @override
  String ruleAfterStart(String n) {
    return 'شروع ہونے کے $n منٹ بعد';
  }

  @override
  String ruleBeforeEnd(String n) {
    return 'ختم ہونے سے $n منٹ پہلے';
  }

  @override
  String ruleBeforeSunrise(String n) {
    return 'طلوع سے $n منٹ پہلے';
  }

  @override
  String ruleWeekly(String n) {
    return 'ہفتہ وار: ہفتے کا آخری شروع + $n منٹ';
  }

  @override
  String roundedDown(String n) {
    return '$n پر نیچے گول';
  }

  @override
  String roundedUp(String n) {
    return '$n پر اوپر گول';
  }

  @override
  String roundedNearest(String n) {
    return '$n پر گول';
  }

  @override
  String get noRounding => 'گول نہیں';

  @override
  String atLeastAfter(String n) {
    return 'شروع سے کم از کم $n منٹ بعد';
  }

  @override
  String jumuahRule(String khutbah, String jamaats) {
    return 'خطبہ $khutbah، جماعت $jamaats';
  }

  @override
  String get jumuahSameAsDhuhr => 'ظہر کی طرح';

  @override
  String get howMasjidSets => 'مسجد وقت کیسے طے کرتی ہے';

  @override
  String get kindFixed => 'مقرر وقت';

  @override
  String get kindFixedNote => 'ہر دن ایک ہی وقت';

  @override
  String get kindAfter => 'اذان کے بعد';

  @override
  String get kindAfterNote => 'شروع ہونے کے اتنے منٹ بعد';

  @override
  String get kindBefore => 'ختم ہونے سے پہلے';

  @override
  String get kindBeforeNote =>
      'نماز کا وقت ختم ہونے سے اتنے منٹ پہلے (فجر میں طلوع)';

  @override
  String get kindWeekly => 'ہفتہ وار';

  @override
  String get kindWeeklyNote => 'ہفتے میں ایک وقت، ہفتے کے آخری شروع سے';

  @override
  String get kindNone => 'جماعت نہیں';

  @override
  String get kindNoneNote => 'اس نماز کے لیے نہ یاد دہانی نہ خاموشی';

  @override
  String get timeLabel => 'وقت';

  @override
  String get minutesLabel => 'منٹ';

  @override
  String get roundResult => 'نتیجہ گول کریں';

  @override
  String get roundOff => 'بند';

  @override
  String get roundDown => 'نیچے';

  @override
  String get roundNearest => 'قریب';

  @override
  String get roundUp => 'اوپر';

  @override
  String get limits => 'حدود';

  @override
  String get neverBefore => 'اس سے پہلے کبھی نہیں';

  @override
  String get neverAfter => 'اس کے بعد کبھی نہیں';

  @override
  String get minAfterAdhan => 'اذان کے کم از کم اتنی دیر بعد';

  @override
  String minAfterAdhanNote(String n) {
    return '$n منٹ، سنتوں کا وقت';
  }

  @override
  String get next14Days => 'اگلے 14 دن';

  @override
  String get changesTag => 'تبدیلی';

  @override
  String saveRule(String prayer) {
    return '$prayer کا اصول محفوظ کریں';
  }

  @override
  String jamaatRuleTitle(String prayer) {
    return '$prayer جماعت';
  }

  @override
  String get khutbah => 'خطبہ';

  @override
  String jamaatN(String n) {
    return 'جماعت $n';
  }

  @override
  String get addJamaat => 'جماعت شامل کریں';

  @override
  String get removeLabel => 'ہٹائیں';

  @override
  String get jumuahHasOwn => 'جمعہ کے اپنے اوقات';

  @override
  String get setTime => 'مقرر کریں';

  @override
  String get locations => 'مقامات';

  @override
  String get currentPlace => 'موجودہ مقام';

  @override
  String coordsZone(String lat, String lon, String zone) {
    return '$lat، $lon، $zone';
  }

  @override
  String get updateAutomatically => 'خود بخود اپ ڈیٹ';

  @override
  String get updateAutomaticallyNote =>
      'ہر نماز سے 30 منٹ پہلے آپ کا مقام دیکھتی ہے';

  @override
  String get saved => 'محفوظ';

  @override
  String get addPlace => 'مقام شامل کریں';

  @override
  String get searchCity => 'شہر تلاش کریں';

  @override
  String get searchHint => 'شہر یا ملک';

  @override
  String get useCurrentLocation => 'میرا موجودہ مقام';

  @override
  String get enterCoordinates => 'نقاط درج کریں';

  @override
  String get cities => 'شہر';

  @override
  String get latitude => 'عرض بلد';

  @override
  String get longitude => 'طول بلد';

  @override
  String get placeName => 'نام';

  @override
  String get useThese => 'یہ استعمال کریں';

  @override
  String get locating => 'آپ کا مقام تلاش ہو رہا ہے…';

  @override
  String get locationDenied =>
      'اس ایپ کے لیے مقام بند ہے۔ شہر تلاش کریں، یا اینڈرائیڈ سیٹنگز میں اجازت دیں۔';

  @override
  String get locationUnavailable => 'مقام نہیں ملا۔ شہر تلاش کریں۔';

  @override
  String get noCities =>
      'کوئی شہر نہیں ملا۔ دوسرا ہجہ آزمائیں، یا نقاط درج کریں۔';

  @override
  String get myLocation => 'میرا مقام';

  @override
  String removePlace(String place) {
    return '$place ہٹائیں';
  }

  @override
  String movedTo(String place) {
    return 'اب اوقات $place کے';
  }

  @override
  String get hijriDate => 'ہجری تاریخ';

  @override
  String hijriToday(String date) {
    return 'آج، $date';
  }

  @override
  String get follow => 'پیروی';

  @override
  String get srcPakistan => 'پاکستان، رویت ہلال کمیٹی';

  @override
  String get srcPakistanNote =>
      'پاکستانی اخبارات والی تاریخ، 29 کی شام چاند دیکھنے کے بعد اعلان۔ تب تک متوقع تاریخ۔';

  @override
  String get srcCalculated => 'حسابی';

  @override
  String get srcCalculatedNote =>
      'جدولی تقویم: برسوں پہلے معلوم، منصوبہ بندی کے لیے؛ اکثر رویت سے ایک دن آگے۔';

  @override
  String get adjustByHand => 'ہاتھ سے تبدیل';

  @override
  String get adjustByHandNote => 'اگر آپ کی مسجد یا مقامی کمیٹی مختلف ہو';

  @override
  String adjustDays(String n) {
    return '$n دن';
  }

  @override
  String get newDateAtMaghrib => 'مغرب پر نئی تاریخ';

  @override
  String get newDateAtMaghribNote => 'ہجری دن غروب سے شروع ہوتا ہے';

  @override
  String get moreSettings => 'ترتیبات';

  @override
  String get groupPrayerTimes => 'نماز کے اوقات';

  @override
  String get groupAlerts => 'اطلاعات';

  @override
  String get groupLook => 'انداز اور زبان';

  @override
  String get groupAbout => 'تعارف';

  @override
  String get atJamaat => 'جماعت پر';

  @override
  String get masjidTimetable => 'مسجد کے اصول';

  @override
  String get setUpAgain => 'دوبارہ ترتیب دیں';

  @override
  String get sunAndMoonRow => 'سورج اور چاند';

  @override
  String get youFace => 'آپ کا رخ';

  @override
  String get turnLeft => 'بائیں مڑیں';

  @override
  String get turnRight => 'دائیں مڑیں';

  @override
  String get facingQibla => 'قبلہ رخ';

  @override
  String qiblaFrom(String deg, String dir) {
    return 'قبلہ حقیقی شمال سے $deg°، $dir';
  }

  @override
  String kmToKaaba(String city, String km) {
    return '$city، کعبہ تک $km کلومیٹر';
  }

  @override
  String get accuracyGood => 'درستی اچھی۔ فون سیدھا رکھیں؛ دھات سے دور۔';

  @override
  String get accuracyLow => 'درستی کم۔ فون کو چند بار 8 کی شکل میں گھمائیں۔';

  @override
  String get holdFlat => 'فون سیدھا رکھیں۔';

  @override
  String noCompass(String deg) {
    return 'اس فون میں قطب نما نہیں۔ شمال سے $deg° رخ کریں: سورج یا کاغذی قطب نما استعمال کریں۔';
  }

  @override
  String get dirN => 'شمال';

  @override
  String get dirNE => 'شمال مشرق';

  @override
  String get dirE => 'مشرق';

  @override
  String get dirSE => 'جنوب مشرق';

  @override
  String get dirS => 'جنوب';

  @override
  String get dirSW => 'جنوب مغرب';

  @override
  String get dirW => 'مغرب';

  @override
  String get dirNW => 'شمال مغرب';

  @override
  String skyTitle(String place, String day) {
    return '$place، $day';
  }

  @override
  String get sunLabel => 'سورج';

  @override
  String sunUp(String deg) {
    return 'افق سے $deg° اوپر';
  }

  @override
  String sunDown(String deg) {
    return 'افق سے $deg° نیچے';
  }

  @override
  String get shadowLabel => 'انسان کا سایہ';

  @override
  String shadowTimes(String x) {
    return 'قد کا $x گنا';
  }

  @override
  String get shadowNone => 'سایہ نہیں: سورج غروب ہے';

  @override
  String get moonLabel => 'چاند';

  @override
  String moonPhaseLine(String phase, String pct) {
    return '$phase، $pct% روشن';
  }

  @override
  String get phaseNew => 'نیا چاند';

  @override
  String get phaseWaxingCrescent => 'بڑھتا ہلال';

  @override
  String get phaseFirstQuarter => 'پہلا چوتھائی';

  @override
  String get phaseWaxingGibbous => 'بڑھتا چاند';

  @override
  String get phaseFull => 'پورا چاند';

  @override
  String get phaseWaningGibbous => 'گھٹتا چاند';

  @override
  String get phaseLastQuarter => 'آخری چوتھائی';

  @override
  String get phaseWaningCrescent => 'گھٹتا ہلال';

  @override
  String nextNewMoon(String when, String time) {
    return 'نیا چاند $when، تقریباً $time';
  }

  @override
  String get daylight => 'دن کی روشنی';

  @override
  String daylightLine(String rise, String set, String length) {
    return 'طلوع $rise، غروب $set: $length دن';
  }

  @override
  String daylightChange(String diff) {
    return 'ایک ہفتہ پہلے سے $diff کم';
  }

  @override
  String daylightLonger(String diff) {
    return 'ایک ہفتہ پہلے سے $diff زیادہ';
  }

  @override
  String get appName => 'اوقاتِ نماز';

  @override
  String get welcomeLine =>
      'آپ کی مسجد کی جماعت کے ساتھ اوقاتِ نماز، صحیح وقت پر خاموش فون، اور ہر نماز کا ریکارڈ۔';

  @override
  String get languageLabel => 'زبان';

  @override
  String get next => 'آگے';

  @override
  String get back => 'پیچھے';

  @override
  String get finish => 'مکمل';

  @override
  String get skip => 'چھوڑیں';

  @override
  String stepOf(String n, String total) {
    return 'مرحلہ $n از $total';
  }

  @override
  String get whereDoYouPray => 'آپ کہاں نماز پڑھتے ہیں؟';

  @override
  String get whereNote => 'اوقات اسی مقام کے لیے ہیں۔ مزید بعد میں شامل کریں۔';

  @override
  String get useMyLocationNote => 'سفر میں ساتھ رہے';

  @override
  String get searchCityNote => 'کراچی، لاہور، لندن…';

  @override
  String chosenPlace(String place) {
    return '$place کے اوقات';
  }

  @override
  String get whichSchool => 'آپ کس مسلک پر ہیں؟';

  @override
  String get whichSchoolNote =>
      'اسی سے عصر کا آغاز، مغرب کا دورانیہ اور ہر نماز کا بہترین وقت طے ہوتا ہے۔ اصول بعد میں بدل سکتے ہیں۔';

  @override
  String asrAt(String time) {
    return 'عصر $time';
  }

  @override
  String get notSureSchool =>
      'یقین نہیں؟ پاکستان کی اکثر مساجد حنفی ہیں۔ امام سے پوچھیں، یا اپنی مسجد کا عصر کا وقت ملائیں۔';

  @override
  String get whenIsJamaat => 'آپ کی مسجد میں جماعت کب ہوتی ہے؟';

  @override
  String get whenIsJamaatNote =>
      'اطلاعات، یاد دہانی اور خاموش فون جماعت کے مطابق ہیں۔ ہر نماز بعد میں درست کریں۔';

  @override
  String get presetSelf => 'ہر نماز خود طے کروں';

  @override
  String get presetSelfNote =>
      'عام اوقات سے شروع: فجر طلوع سے 60 منٹ پہلے، ظہر 1:30، عصر شروع ہونے کے 15 منٹ بعد، مغرب غروب کے 5 منٹ بعد، عشاء پورا ہفتہ ایک ہی وقت۔ ترتیب کے بعد جماعت کے اوقات کھلیں گے تاکہ کوئی بھی بدل سکیں';

  @override
  String get presetHome => 'میں گھر پر پڑھتا ہوں';

  @override
  String get presetHomeNote => 'جماعت نہیں؛ اطلاع وقت شروع ہونے پر';

  @override
  String get letAlertsArrive => 'اطلاعات وقت پر آنے دیں';

  @override
  String get letAlertsNote =>
      'ہر ایک الگ سے پوچھا جائے گا۔ جو نہ چاہیں چھوڑ دیں۔';

  @override
  String get whyNotifications => 'نماز، جماعت اور اختتام کی اطلاعات کے لیے';

  @override
  String get whyExact => 'تاکہ اطلاع ٹھیک منٹ پر آئے';

  @override
  String get whyBattery => 'اینڈرائیڈ ایپ کو نہ روکے';

  @override
  String get whyDnd => 'صرف جماعت پر خودکار خاموشی کے لیے';

  @override
  String get timesShown => 'دکھائے گئے اوقات';

  @override
  String get timesShownIntro =>
      'پانچوں نمازیں ہمیشہ دکھیں گی۔ آج، وجٹس اور گھڑی کے لیے اضافی اوقات چنیں۔';

  @override
  String nTimes(String n) {
    return '$n اوقات';
  }

  @override
  String get showJamaatColumn => 'جماعت کا خانہ';

  @override
  String get showJamaatColumnNote => 'ہر شروع کے وقت کے نیچے';

  @override
  String get showImsakNote => 'فجر سے پہلے سحری ختم';

  @override
  String get showSunriseNote => 'فجر کا اختتام';

  @override
  String get showDuhaNote => 'چاشت کی نماز';

  @override
  String get showMidnightNote => 'عشاء کا اختتام (حنفی پسندیدہ وقت)';

  @override
  String get showQiyamNote => 'رات کا آخری تہائی';

  @override
  String get showTomorrowFajr => 'کل کی فجر';

  @override
  String get showTomorrowFajrNote => 'عشاء کے بعد';

  @override
  String get showEndingTimes => 'اختتامی اوقات';

  @override
  String get showEndingTimesNote =>
      'ختم کا خانہ، ہر نماز کے پسندیدہ وقت کے ساتھ';

  @override
  String get languageNumbers => 'ناموں اور ہندسے';

  @override
  String get languageNote => 'آج، ویجٹس اور گھڑی یہی انتخاب استعمال کرتے ہیں۔';

  @override
  String get digits => 'اعداد';

  @override
  String get digitsWestern => 'مغربی';

  @override
  String get digitsUrdu => 'اردو';

  @override
  String get clock => 'گھڑی';

  @override
  String get clock12 => '12 گھنٹے';

  @override
  String get clock24 => '24 گھنٹے';

  @override
  String get clockUrduNote =>
      'اردو میں 12 گھنٹے کی گھڑی دن کا حصہ بتاتی ہے: صبح، دوپہر، سہ پہر، شام، رات۔';

  @override
  String get exceptionsTitle => 'استثنا، یہ اصولوں پر غالب';

  @override
  String get addException => 'استثنا شامل کریں';

  @override
  String exceptionLine(String prayer, String time) {
    return '$prayer $time';
  }

  @override
  String oneDay(String day) {
    return 'صرف $day';
  }

  @override
  String get newException => 'نیا استثنا';

  @override
  String get prayerLabel => 'نماز';

  @override
  String get fromDay => 'سے';

  @override
  String get toDay => 'تک';

  @override
  String wholeRamadan(String year) {
    return 'پورا رمضان $year';
  }

  @override
  String get saveException => 'استثنا محفوظ کریں';

  @override
  String get removeException => 'استثنا ہٹائیں';

  @override
  String wJamaatAt(String time) {
    return 'جماعت $time';
  }

  @override
  String wInMinAt(String minutes, String masjid) {
    return '$masjid میں $minutes بعد';
  }

  @override
  String wIn(String minutes) {
    return '$minutes بعد';
  }

  @override
  String get wTheMasjid => 'مسجد';

  @override
  String wSilentFrom(String time) {
    return 'خاموش $time';
  }

  @override
  String get wToJamaat => 'جماعت تک';

  @override
  String wToStart(String prayer) {
    return '$prayer تک';
  }

  @override
  String get wLeft => 'باقی';

  @override
  String wOfFive(String n) {
    return '5 میں سے $n';
  }

  @override
  String wMarkPrayed(String prayer) {
    return '$prayer ادا کر لی';
  }

  @override
  String get wAllMarked => 'آج سب مکمل';

  @override
  String wStarts(String time) {
    return 'شروع $time';
  }

  @override
  String get widgetsTitle => 'وجٹس';

  @override
  String get widgetLook => 'انداز';

  @override
  String get lookAsApp => 'ایپ جیسا';

  @override
  String get lookLight => 'روشن';

  @override
  String get lookDark => 'تاریک';

  @override
  String get lookClear => 'شفاف';

  @override
  String get widgetHijri => 'ہجری تاریخ';

  @override
  String get widgetHijriNote => 'تنگ وجٹ میں سب سے پہلے ہٹے';

  @override
  String get widgetsIntro =>
      'پانچ وجٹس: اگلی جماعت، آج، الٹی گنتی، اسمارٹ الٹی گنتی اور ٹریکر بمع نشان کا بٹن۔ یہاں سے شامل کریں، یا ہوم اسکرین پر دیر تک دبائیں، پھر وجٹس۔ ہوم اسکرین پر خالی جگہ چاہیے۔';

  @override
  String get addWidget => 'ہوم اسکرین پر شامل کریں';

  @override
  String get widgetNext => 'اگلی جماعت';

  @override
  String get widgetToday => 'آج';

  @override
  String get widgetCountdown => 'الٹی گنتی';

  @override
  String get widgetTracker => 'ٹریکر';

  @override
  String get widgetNextNote => '4×1: اگلی جماعت، باقی منٹ اور خاموشی کا وقت';

  @override
  String get widgetTodayNote => '4×2: آج کی پانچ نمازیں، شروع اور جماعت';

  @override
  String get widgetCountdownNote => '2×2: اگلی جماعت تک منٹ';

  @override
  String get widgetTrackerNote => '2×2: آج کے نشان اور ادا کرنے کا بٹن';

  @override
  String get pinNotSupported =>
      'یہ لانچر ایپ سے وجٹ شامل نہیں کر سکتا۔ ہوم اسکرین پر دیر تک دبائیں، پھر وجٹس، پھر اوقاتِ نماز۔';

  @override
  String get groupWidgets => 'وجٹس اور گھڑی';

  @override
  String get markLinkTitle => 'لنک سے نشان';

  @override
  String markLinkAsk(String prayer, String day, String status) {
    return 'ایک اور ایپ نے $prayer، $day کو $status نشان کرنے کو کہا۔';
  }

  @override
  String get markLinkBad => 'یہ لنک کسی معلوم نماز کا نہیں۔';

  @override
  String get save => 'محفوظ کریں';

  @override
  String get backupSync => 'بیک اپ اور ہم آہنگی';

  @override
  String get keepInDrive => 'میرا ریکارڈ گوگل ڈرائیو میں رکھیں';

  @override
  String get keepInDriveOff =>
      'بند: آپ کا ریکارڈ صرف اسی فون پر ہے، اور اینڈرائیڈ کے اپنے بیک اپ میں۔ نئے فون پر واپس لانے اور ٹیبلٹ سے بانٹنے کے لیے آن کریں۔';

  @override
  String syncedAt(String when) {
    return '$when ہم آہنگ ہوا۔ آپ کا ریکارڈ آپ کی اپنی ڈرائیو میں رہتا ہے؛ ہم اسے کبھی نہیں دیکھتے۔';
  }

  @override
  String get notSyncedYet =>
      'ابھی ہم آہنگ نہیں ہوا۔ آپ کا ریکارڈ آپ کی اپنی ڈرائیو میں رہتا ہے؛ ہم اسے کبھی نہیں دیکھتے۔';

  @override
  String get syncNow => 'ابھی ہم آہنگ کریں';

  @override
  String get syncing => 'ہم آہنگ ہو رہا ہے…';

  @override
  String get syncSignedOut => 'گوگل دوبارہ سائن اِن مانگ رہا ہے۔';

  @override
  String get syncFailed =>
      'پچھلی ہم آہنگی مکمل نہیں ہوئی۔ یہ خود دوبارہ کوشش کرے گا۔';

  @override
  String get signInAgain => 'دوبارہ سائن اِن';

  @override
  String get syncNotConfigured =>
      'اس بلڈ میں ڈرائیو ہم آہنگی ابھی ترتیب نہیں: ایپ کو گوگل سائن اِن کلائنٹ چاہیے۔ ایکسپورٹ اور خودکاری کام کرتے ہیں۔';

  @override
  String get sharingRecord => 'یہ ریکارڈ بانٹنے والے';

  @override
  String get thisPhone => 'یہ فون';

  @override
  String deviceSynced(String when) {
    return '$when ہم آہنگ';
  }

  @override
  String get restoreDay => 'کوئی دن بحال کریں';

  @override
  String get restoreDayNote =>
      'کسی دن کے آخر کی ترتیبات، جماعت کے اصول اور یاد دہانیاں، پچھلے 30 دنوں سے';

  @override
  String restoreConfirm(String day) {
    return '$day کے آخر کی ترتیبات، جماعت کے اصول اور یاد دہانیاں واپس لائیں؟ نشان لگی نمازیں ویسی ہی رہیں گی۔ دوسرے آلات اگلی ہم آہنگی پر بدل جائیں گے۔';
  }

  @override
  String get restore => 'بحال کریں';

  @override
  String restoredN(String n) {
    return '$n ترتیبات بحال';
  }

  @override
  String get noCopies => 'ابھی کوئی نقل نہیں۔ پہلی اگلی ہم آہنگی پر بنے گی۔';

  @override
  String get exportCsv => 'اسپریڈشیٹ میں ایکسپورٹ';

  @override
  String get exportCsvNote => 'ہر نماز اور کیسے پڑھی، CSV میں';

  @override
  String get advanced => 'مزید';

  @override
  String get automationTitle => 'کسی اور ایپ سے جوڑیں';

  @override
  String get automationNote =>
      'اس فون پر بھروسے کی ایپس، جیسے Tasker یا Automate، کو نشان لگانے اور آپ کے نشانوں کی خبر دینے دیں۔';

  @override
  String get automationHooks => 'خودکاری';

  @override
  String get hookMark =>
      'نماز پر نشان: app.prayertimes.MARK بمع key اور status';

  @override
  String get hookMarked => 'یہاں نشان لگا: app.prayertimes.MARKED';

  @override
  String get hookTimes =>
      'آج کے اوقات: app.prayertimes.TIMES بھیجیں، app.prayertimes.TIMES_RESULT ملے گا';

  @override
  String get hookLink =>
      'نشان کے لیے کھولیں: prayertimes://mark?key=2026-10-09/asr&status=jamaat';

  @override
  String get copy => 'کاپی';

  @override
  String get copied => 'کاپی ہو گیا';

  @override
  String get yourRecord => 'آپ کا ریکارڈ';

  @override
  String get watchPrayed => 'ادا کی';

  @override
  String get watchHowDidYouPray => 'کیسے پڑھی';

  @override
  String get watchSwipeCancel => 'منسوخ کرنے کے لیے دائیں سوائپ';

  @override
  String get watchMarkMadeUp => 'قضا ادا کی';

  @override
  String get watchSynced => 'گھڑی اور فون پر محفوظ';

  @override
  String get watchUndo => 'واپس';

  @override
  String get watchNext => 'اگلی';

  @override
  String watchAdhanAt(String time) {
    return 'اذان $time';
  }

  @override
  String watchSilentFrom(String time) {
    return '$time سے خاموش';
  }

  @override
  String watchJamaatIn(String time, String minutes) {
    return 'جماعت $time · $minutes';
  }

  @override
  String watchStartsIn(String time, String minutes) {
    return 'شروع $time · $minutes';
  }

  @override
  String watchWeekSummary(String jamaat, String owed) {
    return '$jamaat جماعت سے، $owed قضا';
  }

  @override
  String get watchToday => 'آج کے اوقات';

  @override
  String get watchThisWeek => 'یہ ہفتہ';

  @override
  String get watchQibla => 'قبلہ';

  @override
  String watchTurnLeft(String deg) {
    return '$deg° بائیں مڑیں';
  }

  @override
  String watchTurnRight(String deg) {
    return '$deg° دائیں مڑیں';
  }

  @override
  String get watchFacing => 'قبلہ رخ';

  @override
  String get watchNoPhone =>
      'گھڑی پر اوقات بھیجنے کے لیے فون پر ایک بار اوقاتِ نماز کھولیں۔';

  @override
  String get watchNothingOwed => 'کوئی قضا نہیں';

  @override
  String get watchDayLetters => 'ا,پ,م,ب,ج,ج,ہ';

  @override
  String get watchSavedHere => 'گھڑی پر محفوظ؛ جڑنے پر فون کو جائے گا';

  @override
  String get remindersIntro =>
      'آپ کی اپنی یاد دہانیاں، کسی نماز یا اس کی جماعت سے۔';

  @override
  String get newReminder => 'نئی یاد دہانی';

  @override
  String get editReminder => 'یاد دہانی';

  @override
  String get reminderTitle => 'عنوان';

  @override
  String get reminderTitleHint => 'مسجد کے لیے نکلنا';

  @override
  String get timedFrom => 'کس سے';

  @override
  String get prayerStart => 'نماز کا آغاز';

  @override
  String minBefore(String n) {
    return '$n منٹ پہلے';
  }

  @override
  String minAfter(String n) {
    return '$n منٹ بعد';
  }

  @override
  String get atTheTime => 'عین وقت پر';

  @override
  String get repeat => 'دہرائیں';

  @override
  String get everyDay => 'ہر روز';

  @override
  String get alertAs => 'اطلاع بطور';

  @override
  String get asNotification => 'اطلاع';

  @override
  String get asAlarm => 'الارم';

  @override
  String firesTodayAt(String time) {
    return 'آج یہ $time پر بجے گی۔';
  }

  @override
  String firesNextAt(String when) {
    return 'اگلی: $when۔';
  }

  @override
  String get notToday => 'آج نہیں';

  @override
  String get saveReminder => 'یاد دہانی محفوظ کریں';

  @override
  String get deleteReminder => 'یاد دہانی حذف کریں';

  @override
  String reminderRule(String offset, String anchor, String days) {
    return '$offset $anchor · $days';
  }

  @override
  String anchorJamaat(String prayer) {
    return '$prayer جماعت';
  }

  @override
  String nextReminder(String when) {
    return 'اگلی: $when';
  }

  @override
  String get reminderOff => 'بند';

  @override
  String nextReminderFooter(String title, String time) {
    return '$title، $time';
  }

  @override
  String get channelReminders => 'یاد دہانیاں';

  @override
  String get islamicDates => 'اسلامی تاریخیں';

  @override
  String islamicSub(String from, String to, String source) {
    return '$from تا $to، $source تاریخیں';
  }

  @override
  String get filterAll => 'سب';

  @override
  String get filterFasts => 'روزے';

  @override
  String get filterEids => 'عیدیں';

  @override
  String get filterNights => 'راتیں';

  @override
  String get mondaysThursdays =>
      'ہر پیر اور جمعرات، اور ہر مہینے کی 13 سے 15 (ایامِ بیض)';

  @override
  String get tagFast => 'روزہ';

  @override
  String get tagHoliday => 'تعطیل';

  @override
  String get tagNight => 'رات';

  @override
  String get tagNoFasting => 'روزہ نہیں';

  @override
  String get tagHajj => 'حج';

  @override
  String monthBegins(String day) {
    return 'شروع $day';
  }

  @override
  String get evWhiteDays => 'ایامِ بیض کے روزے';

  @override
  String get evMiraj => 'شبِ معراج';

  @override
  String get evBarat => 'شبِ برات';

  @override
  String get evRamadan => 'رمضان کا آغاز';

  @override
  String get evQadr => 'لیلۃ القدر، طاق راتیں';

  @override
  String get evEidFitr => 'عید الفطر';

  @override
  String get evShawwal => 'شوال کے چھ روزے';

  @override
  String get evFirstTen => 'ذوالحجہ کے پہلے دس دن';

  @override
  String get evHajj => 'حج';

  @override
  String get evArafah => 'یومِ عرفہ';

  @override
  String get evEidAdha => 'عید الاضحیٰ';

  @override
  String get evTashreeq => 'ایامِ تشریق';

  @override
  String get evNewYear => 'اسلامی نیا سال';

  @override
  String get evAshura => 'عاشورہ';

  @override
  String get evMilad => 'عید میلاد النبی';

  @override
  String theNightOf(String day) {
    return '$day کی رات';
  }

  @override
  String get islamicNote =>
      'اعلان شدہ مہینے کے بعد کی تاریخیں متوقع ہیں، ہر مہینے رویت ہلال کمیٹی کے اعلان پر پکی ہوتی ہیں۔ حج سعودی تاریخوں پر۔';

  @override
  String get allDates => 'تمام اسلامی تاریخیں';

  @override
  String nextWhiteDays(String range) {
    return 'ایامِ بیض $range';
  }

  @override
  String get calGregorian => 'عیسوی';

  @override
  String get calHijri => 'ہجری';

  @override
  String get showTimes => 'اوقات دکھائیں';

  @override
  String get prevMonth => 'پچھلا مہینہ';

  @override
  String get nextMonth => 'اگلا مہینہ';

  @override
  String chosenDay(String day, String hijri, String rel) {
    return '$day، $hijri، $rel';
  }

  @override
  String get todayWord => 'آج';

  @override
  String get addToCalendar => 'کیلنڈر میں شامل کریں';

  @override
  String get showInCalendar => 'میرے کیلنڈر میں نمازیں دکھائیں';

  @override
  String get showInCalendarNote => '14 دن آگے تک، اوقات یا اصول بدلنے پر تازہ';

  @override
  String get whichCalendar => 'کون سا کیلنڈر';

  @override
  String get phoneOnlyCalendar => 'صرف یہ فون';

  @override
  String get phoneOnlyCalendarNote =>
      'ایپ اس فون پر الگ کیلنڈر بناتی ہے۔ کچھ فون سے باہر نہیں جاتا۔';

  @override
  String get googleCalendarNote =>
      'ویب اور دوسرے آلات پر دکھے گا۔ مشورہ: پہلے گوگل کیلنڈر میں Prayer نام کا کیلنڈر بنائیں۔';

  @override
  String get eventCovers => 'ہر ایونٹ میں';

  @override
  String get coverSilent => 'خاموشی کا وقت';

  @override
  String get coverJamaat => 'جماعت، 15 منٹ';

  @override
  String get coverWhole => 'نماز کا پورا وقت';

  @override
  String get showAsBusy => 'مصروف دکھائیں';

  @override
  String get showAsBusyNote => 'تاکہ جماعت کے وقت میٹنگ نہ رکھی جائے';

  @override
  String get calendarNote =>
      'صرف یہ فون ایونٹس شامل کرتا ہے، تاکہ ٹیبلٹ دوبارہ نہ کرے۔ بند کرنے پر ایپ کے شامل کیے سب ایونٹس ہٹ جاتے ہیں، اور کچھ نہیں۔';

  @override
  String get calendarDenied =>
      'اس ایپ کے لیے کیلنڈر کی اجازت بند ہے۔ اینڈرائیڈ سیٹنگز میں دیں۔';

  @override
  String eventJamaat(String time) {
    return 'جماعت $time';
  }

  @override
  String eventSilent(String from, String to) {
    return 'خاموش $from تا $to';
  }

  @override
  String yearSoFar(String year) {
    return '$year اب تک';
  }

  @override
  String yearShare(String pct) {
    return '$pct وقت پر یا جماعت سے';
  }

  @override
  String get yearViewMonths => 'مہینے';

  @override
  String get yearViewDays => 'ہر دن';

  @override
  String get yearViewPrayers => 'نمازیں';

  @override
  String withJamaatShare(String pct) {
    return '$pct جماعت سے';
  }

  @override
  String monthStats(
    String month,
    String jamaat,
    String ontime,
    String late,
    String missed,
  ) {
    return '$month: $jamaat جماعت سے، $ontime وقت پر، $late تاخیر سے، $missed چھوٹی';
  }

  @override
  String get yearNote =>
      'آپ کا چنا ہوا انداز یاد رکھا جاتا ہے۔ ادا کی گئی قضا ہفتہ اور مہینہ میں قضا کے طور پر دکھتی ہے۔';

  @override
  String get noDataYet => 'اس سال ابھی کچھ نشان نہیں لگا۔';

  @override
  String get monthlyTimetable => 'ماہانہ نقشہ اوقات';

  @override
  String get monthlyTimetableNote =>
      'مہینے کے ہر دن کے شروع اور جماعت کے اوقات';

  @override
  String get startTimes => 'شروع کے اوقات';

  @override
  String get jamaatTimes2 => 'جماعت کے اوقات';

  @override
  String get timetableNote => 'جمعہ کو ظہر کے خانے میں جمعہ کی جماعت ہے۔';

  @override
  String get sharePdf => 'پی ڈی ایف شیئر کریں';

  @override
  String placeAndHijri(String place, String range) {
    return '$place، $range';
  }

  @override
  String get timetable => 'نقشہ اوقات';

  @override
  String get followSystemDark => 'سسٹم کے ڈارک موڈ کے مطابق';

  @override
  String followSystemDarkNote(String light, String dark) {
    return 'عام وقت $light، فون ڈارک موڈ میں ہو تو $dark';
  }

  @override
  String get lightTheme => 'روشن';

  @override
  String get darkTheme => 'تاریک';

  @override
  String get themeNoteClassic => 'سبز نیلا ہیڈر، ڈیفالٹ';

  @override
  String get themeNoteWhite => 'روشن، بغیر رنگین ہیڈر';

  @override
  String get themeNoteDynamic => 'آپ کے وال پیپر سے؛ نمونہ کائی کا ہے';

  @override
  String get themeNoteNight => 'گہرا سلیٹی، شام کے لیے';

  @override
  String get themeNoteBlack => 'OLED کے لیے، خالص سیاہ نہیں';

  @override
  String get appearanceNote =>
      'وجٹس یہی تھیم استعمال کرتے ہیں۔ گھڑی ہمیشہ بلیک۔';

  @override
  String get hadAppBefore => 'پہلے ایپ تھی؟ گوگل ڈرائیو سے بحال کریں';

  @override
  String get restoringFromDrive => 'گوگل ڈرائیو سے بحال ہو رہا ہے…';

  @override
  String get restoreFailed =>
      'گوگل ڈرائیو سے بحال نہیں ہوا۔ کنکشن دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get restoredDone => 'آپ کا ریکارڈ واپس آ گیا۔';

  @override
  String get masjidTimetableTitle => 'مسجد کا نقشہ اوقات';

  @override
  String get importTimetable => 'نقشہ اوقات درآمد کریں';

  @override
  String get importTimetableNote =>
      'CSV فائل جس میں تاریخ اور پانچ نمازوں کے خانے ہوں، مثلاً date, fajr, dhuhr, asr, maghrib, isha۔ جہاں وقت ہو وہ اصولوں کی جگہ استعمال ہو گا۔';

  @override
  String timetableImported(String when, String from, String to, String n) {
    return '$when کو درآمد، $from تا $to، $n دن';
  }

  @override
  String get timetableRemove => 'نقشہ اوقات ہٹائیں';

  @override
  String timetableOk(String n) {
    return 'نقشہ اوقات درآمد ہوا: $n دن۔';
  }

  @override
  String timetableSkipped(String n, String skipped) {
    return 'نقشہ اوقات درآمد ہوا: $n دن، $skipped قطاریں چھوڑی گئیں۔';
  }

  @override
  String get timetableEmpty => 'یہ فائل خالی ہے۔';

  @override
  String get timetableNoDate => 'پہلی قطار میں تاریخ کا خانہ چاہیے۔';

  @override
  String get timetableNoPrayers =>
      'نماز کے خانے نہیں ملے۔ انہیں fajr, dhuhr, asr, maghrib, isha نام دیں۔';

  @override
  String get timetableNoRows => 'کسی قطار میں تاریخ اور وقت نہیں تھے۔';

  @override
  String get timetableWins =>
      'جہاں مسجد کے نقشے میں وقت ہو وہ اس اصول کی جگہ استعمال ہو گا۔';

  @override
  String get presetTimetable => 'میری مسجد نقشہ اوقات شائع کرتی ہے';

  @override
  String get presetTimetableNote =>
      'CSV درآمد کریں؛ ایپ اسی پر چلے گی، جو دن نہ ہوں ان کے لیے آپ کے اصول';

  @override
  String get watchSettingsTitle => 'گھڑی';

  @override
  String get watchPrayedButton => 'پڑھ لی کا بٹن';

  @override
  String get watchAskHow => 'پوچھیں کیسے پڑھی';

  @override
  String get watchAskHowNote => 'جماعت سے، وقت پر یا دیر سے۔ ایک ٹیپ اور';

  @override
  String get watchOneTapTitle => 'ایک ٹیپ، وقت سے فیصلہ';

  @override
  String get watchOneTapNote =>
      'خاموشی کے دوران جماعت؛ ورنہ وقت پر، اور دیر کے وقت کے بعد دیر سے';

  @override
  String get watchSettingsNote =>
      'گھڑی پر اذان بجانا اور جماعت پر خاموش کرنا نہیں ہے: فون دونوں کرتا ہے۔';

  @override
  String get watchAlertsTitle => 'گھڑی پر الرٹ';

  @override
  String get watchVibrateAdhan => 'اذان پر وائبریٹ';

  @override
  String get watchVibrateAdhanNote =>
      'تین لمبی دھڑکنیں۔ پہلے سے بند: گھڑی فون کی اطلاعات دکھاتی ہے';

  @override
  String get watchTapBefore => 'جماعت سے پہلے ٹیپ';

  @override
  String get watchTapBeforeNote =>
      'دس منٹ پہلے ایک ٹیپ، اگر نماز نشان زد نہ ہو';

  @override
  String get watchChange => 'بدلیں';

  @override
  String watchJamaatInShort(String minutes) {
    return 'جماعت میں $minutes';
  }

  @override
  String watchStartsInShort(String minutes) {
    return 'شروع ہونے میں $minutes';
  }

  @override
  String watchDayJamaat(String time) {
    return 'جماعت $time';
  }

  @override
  String watchDayPreferred(String time) {
    return 'افضل $time';
  }

  @override
  String watchDayStarts(String time) {
    return 'شروع $time';
  }

  @override
  String get namesArabic => 'عربی';

  @override
  String get optDhuhrThird => 'وقت کا پہلا تہائی';

  @override
  String get optDhuhrHalf => 'وقت کا پہلا نصف';

  @override
  String get optDhuhrHourBeforeAsr => 'عصر سے ایک گھنٹہ پہلے تک';

  @override
  String get adhanStyleTitle => 'اذان کا انداز';

  @override
  String get adhanFull => 'مکمل اذان';

  @override
  String get adhanFullNote => 'پوری اذان؛ فجر کی اپنی اذان ہے';

  @override
  String get adhanHayya => 'حی علی الصلاۃ، حی علی الفلاح';

  @override
  String get adhanHayyaNote => 'صرف نماز اور کامیابی کی طرف بلاوا';

  @override
  String get adhanTakbeer => 'صرف تکبیر';

  @override
  String get adhanTakbeerNote => 'صرف ابتدائی اللہ اکبر';

  @override
  String get adhanStyleNote =>
      'ایپ کے ساتھ آنے والی اذان (فجر کی اپنی ہے)۔ اپنی آواز کے لیے نیچے فائل منتخب کریں۔';

  @override
  String get actionMadeUp => 'قضا کر لی';

  @override
  String liveStartsAt(String prayer, String time) {
    return '$prayer $time پر';
  }

  @override
  String livePreferredUntil(String prayer, String time) {
    return '$prayer: $time تک بہتر';
  }

  @override
  String liveEnded(String prayer) {
    return '$prayer کا وقت ختم';
  }

  @override
  String get liveEndedText => 'نشان نہیں لگا۔ قضا یا چھوٹ گئی کا نشان لگائیں۔';

  @override
  String get liveTitle => 'لائیو اطلاع';

  @override
  String get liveOnLabel => 'ہر نماز کی ایک لائیو اطلاع';

  @override
  String get liveStartBefore => 'شروع سے پہلے';

  @override
  String get liveStartAfter => 'شروع اور جماعت کے بعد';

  @override
  String get liveJamaatBefore => 'جماعت سے پہلے';

  @override
  String get livePreferredBefore => 'افضل وقت ختم ہونے سے پہلے';

  @override
  String get liveEndBefore => 'وقت ختم ہونے سے پہلے';

  @override
  String get liveOnNote =>
      'ہر نماز کی ایک اطلاع جو وقت کے ساتھ رنگ بدلتی ہے۔ نشان لگانے پر رک جاتی ہے۔';

  @override
  String liveStartBeforeNote(String n) {
    return 'شروع سے $n منٹ پہلے ظاہر ہو اور وقت ختم ہونے تک رہے';
  }

  @override
  String liveStartAfterNote(String n) {
    return 'شروع اور جماعت کے $n منٹ بعد تک';
  }

  @override
  String liveJamaatBeforeNote(String n) {
    return 'جماعت سے $n منٹ پہلے: ایپ کا رنگ';
  }

  @override
  String livePreferredBeforeNote(String n) {
    return 'افضل وقت ختم ہونے سے $n منٹ پہلے بیپ';
  }

  @override
  String liveEndBeforeNote(String n) {
    return 'وقت ختم ہونے سے $n منٹ پہلے: سرخ، بیپ کے ساتھ';
  }

  @override
  String get aboutApp => 'تعارف';

  @override
  String aboutVersion(String version) {
    return 'Prayer Times $version';
  }

  @override
  String get disclaimers => 'اعلانات';

  @override
  String get disclaimerTimes =>
      'نماز کے اوقات آپ کے مقام اور منتخب اصولوں سے حساب کیے جاتے ہیں۔ یہ اندازے ہیں اور مسجد سے چند منٹ مختلف ہو سکتے ہیں۔';

  @override
  String get disclaimerJamaat =>
      'جماعت کے اوقات وہی ہیں جو آپ درج کریں یا مسجد کا نظام الاوقات۔';

  @override
  String get disclaimerHijri =>
      'ہجری تاریخیں حساب سے ہیں اور چاند نظر آنے تک ایک دن کا فرق ہو سکتا ہے۔';

  @override
  String get disclaimerQibla =>
      'قبلہ کی سمت فون کے قطب نما پر منحصر ہے۔ فون کو دھات اور مقناطیس سے دور رکھیں۔';

  @override
  String get disclaimerLocation =>
      'آپ کا مقام صرف نماز کے اوقات اور قبلہ کے لیے استعمال ہوتا ہے۔';

  @override
  String get disclaimerRuling =>
      'یہ ایپ نمازوں کا حساب رکھنے میں مدد دیتی ہے۔ یہ فتویٰ نہیں ہے۔';

  @override
  String get credits => 'اعتراف';

  @override
  String get creditIcon =>
      'ایپ آئیکن: kreatikar کی شاہ فیصل مسجد کی تصویر، Pixabay لائسنس کے تحت۔';

  @override
  String get silentOn => 'خاموش';

  @override
  String get silentOffForPrayer => 'خاموش نہیں';

  @override
  String silentTimingLine(String before, String after) {
    return 'جماعت سے $before منٹ پہلے سے $after منٹ بعد تک';
  }

  @override
  String silentJumuahLine(String before, String after) {
    return 'خطبہ سے $before منٹ پہلے سے آخری جماعت کے $after منٹ بعد تک';
  }

  @override
  String silenceThisPrayer(String prayer) {
    return '$prayer کے لیے فون خاموش کریں';
  }

  @override
  String get silentOwnTiming => 'اپنا وقت';

  @override
  String silentUsesGeneral(String before, String after) {
    return 'عام وقت: $before منٹ پہلے، $after منٹ بعد';
  }

  @override
  String get headerShowLess => 'کم دکھائیں';

  @override
  String get headerShowMore => 'مزید دکھائیں';

  @override
  String toFajr(String duration) {
    return 'فجر میں $duration';
  }

  @override
  String toSunrise(String duration) {
    return 'طلوع میں $duration';
  }

  @override
  String thisMonthsMoon(String month) {
    return 'اس مہینے کا چاند · $month';
  }

  @override
  String get whiteDaysNote => 'سایہ دار: ایام بیض، 13 سے 15 تاریخ۔';

  @override
  String get kindCombined => 'پچھلی نماز کی جماعت کے بعد';

  @override
  String kindCombinedNote(String prayer) {
    return 'جمع: $prayer کی جماعت کے بعد مقررہ وقت';
  }

  @override
  String ruleAfterJamaatOf(String minutes, String prayer) {
    return '$prayer کی جماعت کے $minutes منٹ بعد';
  }

  @override
  String get optDhuhrShafiAsr => 'ایک مثل عصر تک (حنفی)';

  @override
  String get optDhuhrAsrStart => 'عصر شروع ہونے تک (جعفری)';

  @override
  String get methodMwl => 'مسلم ورلڈ لیگ';

  @override
  String get methodEgyptian => 'مصری ادارہ';

  @override
  String get methodUmmAlQura => 'ام القریٰ، مکہ';

  @override
  String get methodDubai => 'دبئی';

  @override
  String get methodMoonsighting => 'مون سائٹنگ کمیٹی';

  @override
  String get methodIsna => 'اسنا، شمالی امریکہ';

  @override
  String get methodKuwait => 'کویت';

  @override
  String get methodQatar => 'قطر';

  @override
  String get methodSingapore => 'سنگاپور';

  @override
  String get methodTehran => 'تہران یونیورسٹی';

  @override
  String get methodTurkey => 'دیانت، ترکی';

  @override
  String fajrAngle(String deg) {
    return 'فجر $deg°';
  }

  @override
  String ishaAngle(String deg) {
    return 'عشاء $deg°';
  }

  @override
  String ishaAfterSunset(String minutes) {
    return 'غروب کے $minutes منٹ بعد عشاء';
  }

  @override
  String get optDawnMethod => 'حساب کے طریقے کا زاویہ';

  @override
  String streakDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'مکمل دنوں کا سلسلہ: $n دن',
    );
    return '$_temp0';
  }

  @override
  String streakShort(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n دن کا تسلسل',
      one: '1 دن کا تسلسل',
    );
    return '$_temp0';
  }

  @override
  String get streakNone => 'ابھی کوئی سلسلہ نہیں';

  @override
  String get optDuskMethod => 'حساب کے طریقے کا زاویہ';

  @override
  String get optDusk18 => '18° پر شفق';

  @override
  String get optDusk17 => '17° پر شفق';

  @override
  String get optDusk15 => '15° پر شفق';

  @override
  String get optIsha90 => 'غروب کے 90 منٹ بعد';

  @override
  String phaseStartsIn(String duration) {
    return '$duration میں شروع';
  }

  @override
  String phasePreferredEndsIn(String duration) {
    return 'بہتر وقت $duration میں ختم';
  }

  @override
  String phaseEndsIn(String duration) {
    return '$duration میں ختم';
  }

  @override
  String goToNextDay(String day) {
    return 'اگلا دن: $day';
  }

  @override
  String liveNextTitle(String prayer, String time) {
    return 'اگلی: $prayer $time پر';
  }

  @override
  String get wSmartStarts => 'شروع';

  @override
  String get wSmartJamaat => 'جماعت';

  @override
  String get wSmartPreferred => 'افضل وقت ختم';

  @override
  String get wSmartEnds => 'وقت ختم';

  @override
  String wSmartAt(String time) {
    return '$time پر';
  }

  @override
  String get wStale => 'اوقات کے لیے ایپ کھولیں';

  @override
  String get widgetSmart => 'اسمارٹ الٹی گنتی';

  @override
  String get widgetSmartNote => '3×2: شروع، جماعت، افضل وقت اور اختتام تک';

  @override
  String get wPreferredShort => 'افضل';

  @override
  String get wChipStart => 'شروع';

  @override
  String get wChipJamaat => 'جماعت';

  @override
  String get wChipPreferred => 'افضل';

  @override
  String get wChipEnds => 'ختم';

  @override
  String wNextAt(String prayer, String time) {
    return 'اگلی: $prayer $time پر';
  }

  @override
  String wPrayedCount(String n) {
    return 'آج $n میں سے 5 ادا';
  }

  @override
  String wPrayerStarted(String prayer) {
    return '$prayer شروع';
  }

  @override
  String get azanWithoutJamaat => 'جماعت کے وقت کے بغیر شروع پر اذان';

  @override
  String get azanWithoutJamaatNote =>
      'جس نماز کی جماعت کا وقت نہ ہو اس کی اذان شروع ہوتے ہی چلتی ہے۔ بند ہو تو بیپ بجتا ہے۔';

  @override
  String get tgtPref => 'افضل وقت ختم';

  @override
  String get tgtSoon => 'ختم ہونے کو';

  @override
  String get wChipSoon => 'جلد';

  @override
  String get timeStart => 'شروع';

  @override
  String get timeJamaat => 'جماعت';

  @override
  String get timePref => 'افضل';

  @override
  String get timeSoon => 'جلد';

  @override
  String get timeEnd => 'ختم';

  @override
  String phaseSoonIn(String duration) {
    return '$duration میں ختم ہونے کو';
  }

  @override
  String get kindExpression => 'فارمولا';

  @override
  String get kindExpressionNote => 'اپنا فارمولا، مثلاً ceil(start, 15) + 15';

  @override
  String get exprFormula => 'فارمولا';

  @override
  String get exprHint => 'ceil(start, 15) + 15';

  @override
  String get exprNoTime => 'آج اس فارمولے سے کوئی وقت نہیں نکلتا';

  @override
  String get fdTitle => 'فارمولے کی رہنمائی';

  @override
  String get fdIntro =>
      'فارمولا جماعت کا وقت نکالتا ہے۔ وقت آدھی رات کے بعد کے منٹ ہوتے ہیں، یعنی 13:30 کا مطلب 810؛ گھڑی کا وقت لکھنے کے لیے at(13, 30) لکھیں۔ لکھتے ہی اگلے 14 دن بدل جاتے ہیں۔';

  @override
  String get fdNames => 'نام';

  @override
  String get fdStart => 'اس نماز کا آغاز';

  @override
  String get fdEnd => 'اس نماز کا اختتام';

  @override
  String get fdPreferredEnd =>
      'اس کا افضل وقت کا اختتام (جہاں نہ ہو وہاں اختتام)';

  @override
  String get fdSun => 'طلوع، غروب اور آدھی رات';

  @override
  String get fdLatestStart =>
      'اس ہفتے اس نماز کا سب سے دیر کا آغاز (ہفتہ وار قاعدے کے لیے)';

  @override
  String get fdWeekday => 'ہفتے کا دن، پیر 1 تا اتوار 7';

  @override
  String get fdFriday => 'جمعہ کو 1، ورنہ 0';

  @override
  String get fdDate => 'مہینے کی تاریخ اور مہینے کا نمبر';

  @override
  String get fdPrayerTimes =>
      'ہر نماز کا آغاز اور اختتام، مثلاً asr_start، isha_end';

  @override
  String get fdJamaats =>
      'پہلی نماز کی جماعت: fajr_jamaat، dhuhr_jamaat، asr_jamaat، maghrib_jamaat';

  @override
  String get fdFunctions => 'فنکشن';

  @override
  String get fdRound =>
      'step کے مضرب تک اوپر، نیچے یا قریب ترین (چھوڑ دیں تو 1)';

  @override
  String get fdMinMax =>
      'سب سے چھوٹا، سب سے بڑا، x کی مقدار، اور x کو low اور high کے درمیان رکھنا';

  @override
  String get fdAt => 'گھڑی کا وقت منٹوں میں: at(13, 30) یعنی 810';

  @override
  String get fdOperators => 'علامات';

  @override
  String get fdMath =>
      'جمع، تفریق، ضرب، تقسیم؛ // تقسیم کر کے نیچے گول کرتا ہے؛ % باقی؛ ** طاقت';

  @override
  String get fdCompare => 'موازنہ، اور شرطوں کو ملانا';

  @override
  String get fdIf => 'ایک قدر یا دوسری، جیسے Python میں';

  @override
  String get fdExamples => 'مثالیں (استعمال کے لیے دبائیں)';

  @override
  String get fdEx1 => 'آغاز کو 15 منٹ تک اوپر گول کریں، پھر 15 جوڑیں';

  @override
  String get fdEx2 => 'اختتام سے ایک گھنٹہ پہلے، 5 تک نیچے گول (فجر)';

  @override
  String get fdEx3 => 'مغرب کی جماعت کے 10 منٹ بعد عشاء';

  @override
  String get fdEx4 => 'جمعہ کو مقررہ وقت، باقی دنوں گول کیا ہوا';

  @override
  String get fdEx5 => 'ہفتہ وار: ہفتے کا دیر کا آغاز 5 تک نیچے گول، جمع 10';

  @override
  String get fdNote =>
      'حدیں (اس سے پہلے نہیں، اس کے بعد نہیں، اذان کے کم از کم N منٹ بعد) نتیجے پر پھر بھی لاگو ہوتی ہیں۔ ناکام فارمولا جماعت کا وقت نہیں دیتا اور ایڈیٹر وجہ بتاتا ہے۔';

  @override
  String get hapticsTitle => 'ہیپٹکس';

  @override
  String get hapticsNote =>
      'ٹیپ، سوئچ یا نماز کے نشان پر ہلکی سی تھرتھراہٹ۔ اینڈرائیڈ کی اپنی ٹچ فیڈبیک کی ترتیب پھر بھی لاگو ہوتی ہے۔';

  @override
  String get alertLogTitle => 'الرٹ لاگ';

  @override
  String get alertLogLink => 'الرٹ لاگ';

  @override
  String get alertLogIntro =>
      'جب کوئی الرٹ نہ آئے: آگے کیا طے ہے، اور جو الرٹ چلے ان کے ساتھ کیا ہوا۔';

  @override
  String get alertLogComing => 'آنے والے';

  @override
  String get alertLogRecent => 'حالیہ';

  @override
  String get alertLogNothing => 'ابھی کچھ نہیں';

  @override
  String get alertLogRefresh => 'تازہ کریں';

  @override
  String hijriMonthBeganAsk(String month) {
    return '$month کب شروع ہوا؟';
  }

  @override
  String hijriTodayIs(String date) {
    return 'آج $date ہے';
  }

  @override
  String hijriTodayWouldBe(String date) {
    return 'آج $date ہوگا';
  }

  @override
  String get hijriConfirmNote =>
      'اس مہینے کا کمیٹی کا اعلان ابھی ایپ میں نہیں آیا۔ اگر آپ نے دیکھ لیا ہے تو دن کی تصدیق کریں، پھر تاریخ کے ساتھ متوقع نہیں لکھا آئے گا۔';

  @override
  String hijriConfirmDay(String date) {
    return '$date کی تصدیق کریں';
  }

  @override
  String hijriBegan(String date) {
    return '$date کو شروع ہوا';
  }

  @override
  String get hijriConfirmedByYou => 'آپ نے تصدیق کی';

  @override
  String get hijriChange => 'بدلیں';

  @override
  String hijriNextExpected(String month) {
    return '$month اپنی پہلی تاریخ سے پھر متوقع کہے گا، جب تک آپ تصدیق نہ کریں یا کمیٹی کی تاریخ ایپ میں نہ آ جائے۔';
  }

  @override
  String skyNow(String time) {
    return 'ابھی $time';
  }

  @override
  String skyBackToNow(String time) {
    return 'واپس ابھی پر، $time';
  }

  @override
  String moonLit(String percent) {
    return 'چاند $percent% روشن';
  }

  @override
  String get duhaShort => 'ضحیٰ';

  @override
  String alertSilentNoAccess(String prayer) {
    return '$prayer کے لیے فون خاموش نہیں ہو سکا';
  }

  @override
  String get alertSilentNoAccessText =>
      'خودکار خاموشی کے لیے ڈو ناٹ ڈسٹرب کی اجازت چاہیے۔ اجازت دینے کے لیے ٹیپ کریں۔';

  @override
  String get silentNeedsAccessShort => 'اجازت چاہیے';

  @override
  String get silentNeedsAccessAria =>
      'خودکار خاموشی فون خاموش نہیں کر سکتی: ڈو ناٹ ڈسٹرب کی اجازت بند ہے۔ خودکار خاموشی میں اجازت دیں';

  @override
  String get hijriOnline => 'آن لائن تصدیق';

  @override
  String get hijriOnlineNote =>
      'تاریخ روزنامہ جنگ کی ویب سائٹ سے لی جاتی ہے، اور جنگ نہ کھلے تو کمیٹی کے اعلانات کی ایک عوامی فہرست سے۔ دونوں نہ چلیں تو تاریخ متوقع کہے گی۔';

  @override
  String get hijriOnlineChecking => 'دیکھ رہے ہیں…';

  @override
  String get hijriOnlineCheckNow => 'ابھی دیکھیں';

  @override
  String get hijriOnlineNotYet => 'ابھی نہیں دیکھا';

  @override
  String hijriOnlineFromJang(String time) {
    return '$time پر دیکھا: روزنامہ جنگ';
  }

  @override
  String hijriOnlineFromList(String time) {
    return '$time پر دیکھا: متبادل فہرست';
  }

  @override
  String hijriOnlineFailed(String time) {
    return '$time پر دیکھا: جنگ یا متبادل فہرست نہیں کھلی';
  }

  @override
  String get hijriFromJang => 'روزنامہ جنگ سے';

  @override
  String get hijriFromList => 'pakistan-hijri فہرست سے';

  @override
  String get watchTimeHasEnded => 'وقت ختم ہو گیا';

  @override
  String get groupUpdates => 'اپ ڈیٹ';

  @override
  String get updateWhatsNew => 'کیا نیا ہے';

  @override
  String get updateCheck => 'نئے ورژن دیکھیں';

  @override
  String get updateCheckNote =>
      'ایپ کھلی ہو تو دن میں ایک بار GitHub سے پوچھتی ہے۔ GitHub کو صرف آپ کے فون کا انٹرنیٹ پتہ نظر آتا ہے۔';

  @override
  String get updateCheckNow => 'ابھی دیکھیں';

  @override
  String get updateChecking => 'دیکھا جا رہا ہے…';

  @override
  String updateUpToDate(String time) {
    return 'تازہ ترین ہے، $time پر دیکھا';
  }

  @override
  String updateCheckFailed(String time) {
    return '$time پر GitHub سے رابطہ نہ ہو سکا';
  }

  @override
  String get updateNotChecked => 'ابھی نہیں دیکھا';

  @override
  String get navMoreUpdate => 'مزید، نیا ورژن آ گیا ہے';

  @override
  String watchUpdateIsOut(String version) {
    return 'ورژن $version آ گیا ہے';
  }

  @override
  String get watchUpdateNote => 'فون سے بھیجیں';

  @override
  String watchUpdateReady(String version) {
    return 'ورژن $version تیار · انسٹال کے لیے دبائیں';
  }

  @override
  String get watchUpdateNotAllowed => 'ایک بار adb سے انسٹال کی اجازت دیں';

  @override
  String get watchUpdateInstalling =>
      'انسٹال ہو رہا ہے… اگلی اسکرین پر تصدیق کریں';

  @override
  String get updateSending => 'گھڑی کو بھیجا جا رہا ہے…';

  @override
  String get updateNoWatch =>
      'کوئی گھڑی منسلک نہیں۔ بلوٹوتھ دیکھیں اور دوبارہ کوشش کریں';

  @override
  String get updateDownloadFailed =>
      'گھڑی کی ایپ ڈاؤن لوڈ نہ ہو سکی۔ دوبارہ کوشش کریں';

  @override
  String get updateSendFailed => 'گھڑی کو نہ بھیجا جا سکا۔ دوبارہ کوشش کریں';

  @override
  String aboutWatchVersion(String version) {
    return 'گھڑی کی ایپ $version';
  }

  @override
  String get updateBoth => 'فون اور گھڑی اپ ڈیٹ کریں';

  @override
  String get updatePhone => 'فون کی ایپ اپ ڈیٹ کریں';

  @override
  String get updateWatch => 'گھڑی کی ایپ اپ ڈیٹ کریں';

  @override
  String get updatePhoneInstalling =>
      'انسٹال ہو رہا ہے… اینڈرائیڈ تصدیق مانگ سکتا ہے';

  @override
  String get updateNeedsPermission =>
      'Prayer times کو ایپس انسٹال کرنے کی اجازت دیں، پھر دوبارہ دبائیں';

  @override
  String get updatePhoneFailed =>
      'فون کی ایپ اپ ڈیٹ نہ ہو سکی۔ دوبارہ کوشش کریں';

  @override
  String get updateWatchSent =>
      'بھیج دیا۔ گھڑی خود انسٹال کرے گی یا اس کی اطلاع دبانے کو کہے گی';

  @override
  String updateBanner(String version, String action) {
    return '$action: ورژن $version';
  }

  @override
  String get updateBrowserFallback =>
      'ایپ میں اپ ڈیٹ نہ ہو سکی۔ براؤزر میں ڈاؤن لوڈ کے لیے دبائیں';

  @override
  String get updateWrongSigner =>
      'یہ ڈاؤن لوڈ انسٹال شدہ ایپ جیسے دستخط والا نہیں، اس لیے انسٹال نہیں ہوا';

  @override
  String updateDownloadingPct(String percent) {
    return 'ڈاؤن لوڈ ہو رہا ہے $percent%';
  }

  @override
  String updateSendingPct(String percent) {
    return 'گھڑی کو بھیجا جا رہا ہے $percent%';
  }

  @override
  String get updateWaitingWatch => 'گھڑی کی تصدیق کا انتظار…';

  @override
  String get updateReadyOnWatch =>
      'گھڑی پر تیار۔ گھڑی خود انسٹال کرے گی یا اطلاع سے پوچھے گی';

  @override
  String get updateWatchCurrent => 'گھڑی پر یہی ورژن پہلے سے ہے';

  @override
  String get statusListTitle => 'نمازیں';

  @override
  String get statusNoteJamaat => 'جماعت سے پڑھی۔';

  @override
  String get statusNoteOnTime => 'اکیلے، وقت پر پڑھی۔';

  @override
  String get statusNoteLate => 'پسندیدہ وقت کے بعد، وقت کے اندر پڑھی۔';

  @override
  String get statusNoteMissed =>
      'نہ پڑھی نہ قضا کی۔ پڑھ لیں تو ادا کر لی پر ٹیپ کریں۔';

  @override
  String get statusNoteMadeUp => 'چھوٹ گئی، پھر بعد میں پڑھی (قضا)۔';

  @override
  String get rangeLast7 => 'آخری 7 دن';

  @override
  String get rangeHijriMonth => 'یہ ہجری مہینہ';

  @override
  String get rangeLast30 => 'آخری 30 دن';

  @override
  String get rangeLast3Months => 'آخری 3 مہینے';

  @override
  String get rangeAllDates => 'تمام تاریخیں';

  @override
  String get rangeCustom => 'اپنی مرضی';

  @override
  String get rangeCustomSub => 'پہلا اور آخری دن چنیں';

  @override
  String rangeFromDate(String date) {
    return '$date سے';
  }

  @override
  String rangeSinceStarted(String date) {
    return 'نشان لگانا شروع کرنے سے، $date';
  }

  @override
  String get dateRangeTitle => 'تاریخوں کی حد';

  @override
  String get allPrayers => 'تمام نمازیں';

  @override
  String get prayersTitle => 'نمازیں';

  @override
  String get prayersAll => 'سب';

  @override
  String prayersShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نمازیں دکھائیں',
      one: '1 نماز دکھائیں',
    );
    return '$_temp0';
  }

  @override
  String get sortTitle => 'ترتیب';

  @override
  String get sortNewest => 'پہلے نئی';

  @override
  String get sortOldest => 'پہلے پرانی';

  @override
  String get groupTitle => 'گروپ';

  @override
  String get groupDate => 'تاریخ کے لحاظ سے';

  @override
  String get groupPrayer => 'نماز کے لحاظ سے';

  @override
  String get listEmptyTitle => 'یہاں کچھ نہیں';

  @override
  String get listEmptyBody =>
      'اس حد میں اس حالت کی کوئی نماز نہیں۔ پیچھے دیکھنے کے لیے تمام تاریخیں کھولیں۔';

  @override
  String listMoreBefore(int count, String date) {
    return '$date سے پہلے $count اور';
  }

  @override
  String madeUpDone(String prayer, String day) {
    return '$prayer، $day ادا کر لی';
  }

  @override
  String get undoAction => 'واپس';

  @override
  String statusCount(int count, String status) {
    return '$count $status';
  }

  @override
  String endedAt(String time) {
    return '$time پر ختم';
  }

  @override
  String get missedBadgeTitle => 'قضا کا نشان';

  @override
  String get missedBadgeNote =>
      'کیلنڈر ٹیب، گھڑی اور فہرست قضا نمازیں کتنے پیچھے تک گنتے ہیں۔';

  @override
  String get missedBadgeOff => 'بند';
}
