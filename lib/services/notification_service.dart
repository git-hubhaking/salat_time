import 'package:adhan/adhan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'prayer_service.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'salat_channel_v1',
      'Prayer Alerts',
      channelDescription: 'Alerts at salat time',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    ),
    iOS: DarwinNotificationDetails(presentSound: true, presentAlert: true),
  );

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

  /// Schedules alerts for the next 7 days. Call on every app open.
  static Future<void> scheduleWeek(
    Coordinates coords,
    Set<String> mutedPrayers,
  ) async {
    await _plugin.cancelAll();
    final now = DateTime.now();

    for (int day = 0; day < 7; day++) {
      final prayers = PrayerService.forDate(
        coords,
        now.add(Duration(days: day)),
      );

      for (int i = 0; i < prayers.length; i++) {
        final p = prayers[i];
        if (mutedPrayers.contains(p.name)) continue;
        if (!p.time.isAfter(now)) continue;

        await _plugin.zonedSchedule(
          day * 10 + i,
          'It\'s time for ${p.name} 🕌',
          'Time to pray ${p.name} (${p.arabic}). Come to success.',
          tz.TZDateTime.from(p.time, tz.UTC), // same instant, any timezone
          _details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  /// For testing: fires an alert in 5 seconds.
  static Future<void> scheduleTest() async {
    await _plugin.zonedSchedule(
      999,
      'Test Alert 🕌',
      'Your salat alerts are working!',
      tz.TZDateTime.from(
        DateTime.now().add(const Duration(seconds: 5)),
        tz.UTC,
      ),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
