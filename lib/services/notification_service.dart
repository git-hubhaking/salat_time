import 'package:adhan/adhan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'prayer_service.dart';
import 'settings_service.dart';
import 'strings.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tzdata.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  // Android fixes a channel's sound, so each sound gets its own channel
  static NotificationDetails _details(String sound) {
    final custom = sound == 'custom' ? SettingsService.customUri : null;
    final AndroidNotificationSound? androidSound = custom != null
        ? UriAndroidNotificationSound(custom)
        : (sound == 'azan' || sound == 'azan2')
        ? RawResourceAndroidNotificationSound(sound)
        : null;
    final id = custom != null
        ? 'custom_${custom.split('/').last}'
        : (sound.isEmpty ? 'default' : sound);

    return NotificationDetails(
      android: AndroidNotificationDetails(
        'salat_$id',
        'Prayer alerts ($id)',
        importance: Importance.max,
        priority: Priority.high,
        sound: androidSound,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
      iOS: const DarwinNotificationDetails(
        presentSound: true,
        presentAlert: true,
      ),
    );
  }

  static Future<void> _schedule(
    int id,
    String title,
    String body,
    DateTime time,
  ) async {
    Future<void> send(String sound) => _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(time, tz.UTC),
      _details(sound),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    try {
      await send(SettingsService.sound);
    } catch (_) {
      await send(''); // sound file missing: use the default sound
    }
  }

  /// Schedules waqt and jamaat alerts for the next 7 days.
  static Future<void> scheduleWeek(Coordinates coords) async {
    await _plugin.cancelAll();
    final now = DateTime.now();

    for (int day = 0; day < 7; day++) {
      final prayers = PrayerService.forDate(
        coords,
        DateTime(now.year, now.month, now.day + day, 12),
      );

      for (int i = 0; i < prayers.length; i++) {
        final p = prayers[i];
        if (SettingsService.muted.contains(p.name)) continue;

        if (p.time.isAfter(now)) {
          await _schedule(
            day * 20 + i * 2,
            L.t('waqtTitle', L.t(p.name)),
            L.t('waqtBody'),
            p.time,
          );
        }

        final j = SettingsService.jamaatTime(p.name, p.time);
        if (j != null && j.isAfter(now)) {
          await _schedule(
            day * 20 + i * 2 + 1,
            L.t('jamaatTitle', L.t(p.name)),
            L.t('jamaatBody'),
            j,
          );
        }
      }
    }
  }

  /// Fires an alert in 5 seconds.
  static Future<void> scheduleTest() => _schedule(
    999,
    L.t('testTitle'),
    L.t('testBody'),
    DateTime.now().add(const Duration(seconds: 10)),
  );
}
