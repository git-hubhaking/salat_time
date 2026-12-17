import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class L {
  static final lang = ValueNotifier<String>('bn');
  static const _codes = ['en', 'bn', 'ar'];

  static Future<void> load() async {
    await initializeDateFormatting();
    final p = await SharedPreferences.getInstance();
    lang.value = p.getString('lang') ?? 'bn';
  }

  static Future<void> set(String code) async {
    lang.value = code;
    final p = await SharedPreferences.getInstance();
    await p.setString('lang', code);
  }

  static String t(String key, [String prayer = '']) =>
      _text[key]![_codes.indexOf(lang.value)].replaceAll('{p}', prayer);

  static String digits(String s) {
    if (lang.value == 'en') return s;
    final d = lang.value == 'bn' ? '০১২৩৪৫৬৭৮৯' : '٠١٢٣٤٥٦٧٨٩';
    return s.replaceAllMapped(RegExp('[0-9]'), (m) => d[int.parse(m[0]!)]);
  }

  // [English, Bangla, Arabic]
  static const _text = {
    'app': ['Salat Time', 'সালাত টাইম', 'أوقات الصلاة'],
    'Fajr': ['Fajr', 'ফজর', 'الفجر'],
    'Dhuhr': ['Dhuhr', 'যোহর', 'الظهر'],
    'Asr': ['Asr', 'আসর', 'العصر'],
    'Maghrib': ['Maghrib', 'মাগরিব', 'المغرب'],
    'Isha': ['Isha', 'এশা', 'العشاء'],
    'nextWaqt': ['Next: {p} time', 'পরবর্তী: {p} ওয়াক্ত', 'التالي: وقت {p}'],
    'nextJamaat': [
      'Next: {p} jamaat',
      'পরবর্তী: {p} জামাত',
      'التالي: جماعة {p}',
    ],
    'at': ['At', 'সময়', 'الساعة'],
    'default': ['Phone default', 'ফোনের ডিফল্ট', 'صوت الهاتف'],
    'azan': ['Azan', 'আজান', 'أذان'],
    'test': ['Test', 'পরীক্ষা', 'تجربة'],
    'testSoon': [
      'Test alert in 10 seconds',
      '১০ সেকেন্ডে পরীক্ষামূলক অ্যালার্ট',
      'تنبيه تجريبي بعد ١٠ ثوان',
    ],
    'choose': [
      'Choose sound from phone',
      'ফোন থেকে শব্দ বাছুন',
      'اختر صوتًا من الهاتف',
    ],
    'fileError': [
      'Could not add this file (needs Android 10+)',
      'ফাইলটি যোগ করা যায়নি (অ্যান্ড্রয়েড ১০+ লাগবে)',
      'تعذرت إضافة الملف (يتطلب أندرويد ١٠+)',
    ],
    'setJamaat': [
      'Set mosque jamaat time',
      'মসজিদের জামাতের সময় দিন',
      'حدد وقت الجماعة',
    ],
    'jamaat': ['Jamaat', 'জামাত', 'الجماعة'],
    'pickHelp': ['{p} jamaat time', '{p} জামাতের সময়', 'وقت جماعة {p}'],
    'early': [
      'Jamaat cannot be before {p} begins',
      '{p} ওয়াক্ত শুরুর আগে জামাত হতে পারে না',
      'لا تكون الجماعة قبل وقت {p}',
    ],
    'ok': ['OK', 'ঠিক আছে', 'موافق'],
    'cancel': ['Cancel', 'বাতিল', 'إلغاء'],
    'waqtTitle': [
      '{p} time has started 🕌',
      '{p} ওয়াক্ত শুরু হয়েছে 🕌',
      'دخل وقت {p} 🕌',
    ],
    'waqtBody': [
      'It is time to pray.',
      'নামাজের সময় হয়েছে।',
      'حان وقت الصلاة.',
    ],
    'jamaatTitle': [
      '{p} jamaat now 🕌',
      '{p} জামাত এখন 🕌',
      'جماعة {p} الآن 🕌',
    ],
    'jamaatBody': [
      'Salat is starting at your mosque.',
      'আপনার মসজিদে সালাত শুরু হচ্ছে।',
      'تقام الصلاة في مسجدك.',
    ],
    'testTitle': [
      'Test alert 🕌',
      'পরীক্ষামূলক অ্যালার্ট 🕌',
      'تنبيه تجريبي 🕌',
    ],
    'testBody': [
      'This is your alert sound.',
      'এটি আপনার অ্যালার্টের শব্দ।',
      'هذا صوت التنبيه.',
    ],
  };
}
