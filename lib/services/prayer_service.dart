import 'package:adhan/adhan.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

class PrayerItem {
  final String name;
  final String arabic;
  final IconData icon;
  final DateTime time;
  const PrayerItem(this.name, this.arabic, this.icon, this.time);
}

class PrayerService {
  // Default: Dhaka, Bangladesh (used if location is denied)
  static final Coordinates _dhaka = Coordinates(23.8103, 90.4125);

  static Future<Coordinates> getCoordinates() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return _dhaka;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return Coordinates(pos.latitude, pos.longitude);
    } catch (_) {
      return _dhaka;
    }
  }

  /// Returns the 5 daily prayers for a given date.
  static List<PrayerItem> forDate(Coordinates c, DateTime date) {
    final params = CalculationMethod.karachi.getParameters()
      ..madhab = Madhab.hanafi; // Bangladesh standard
    final t = PrayerTimes(c, DateComponents.from(date), params);

    return [
      PrayerItem('Fajr', 'الفجر', Icons.wb_twilight, t.fajr.toLocal()),
      PrayerItem('Dhuhr', 'الظهر', Icons.wb_sunny, t.dhuhr.toLocal()),
      PrayerItem('Asr', 'العصر', Icons.light_mode, t.asr.toLocal()),
      PrayerItem('Maghrib', 'المغرب', Icons.wb_twilight, t.maghrib.toLocal()),
      PrayerItem('Isha', 'العشاء', Icons.nights_stay, t.isha.toLocal()),
    ];
  }
}
