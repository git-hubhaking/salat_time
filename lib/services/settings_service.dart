import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const _prayers = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  static String sound = '';
  static String? customUri, customName;
  static final Set<String> muted = {};
  static final Map<String, int> jamaat = {};

  static Map<String, String> get sounds => {
    '': 'Phone default',
    'azan': 'Azan',
    'azan2': 'Azan 2',
    if (customUri != null) 'custom': customName ?? 'My sound',
  };

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    sound = p.getString('sound') ?? '';
    customUri = p.getString('customUri');
    customName = p.getString('customName');
    muted
      ..clear()
      ..addAll(p.getStringList('muted') ?? []);
    jamaat.clear();
    for (final n in _prayers) {
      final v = p.getInt('jamaat_$n');
      if (v != null) jamaat[n] = v;
    }
  }

  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('sound', sound);
    if (customUri != null) await p.setString('customUri', customUri!);
    if (customName != null) await p.setString('customName', customName!);
    await p.setStringList('muted', muted.toList());
    for (final n in _prayers) {
      final v = jamaat[n];
      v == null ? await p.remove('jamaat_$n') : await p.setInt('jamaat_$n', v);
    }
  }

  // Maghrib is saved as minutes after sunset, others as clock time
  static DateTime? jamaatTime(String name, DateTime waqt) {
    final v = jamaat[name];
    if (v == null) return null;
    if (name == 'Maghrib') return waqt.add(Duration(minutes: v));
    return DateTime(waqt.year, waqt.month, waqt.day, v ~/ 60, v % 60);
  }
}
