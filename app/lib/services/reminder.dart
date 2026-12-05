import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// The good wish "Remind me" (6 Dec 2026, docs/good-wish.md): one local reminder on this phone when
/// Jupiter's hour starts. Nothing goes through a server, so nothing about it is stored anywhere but
/// here. It uses the phone's notification permission (the same one the daily note asks for) and
/// asks for it only when someone taps "Remind me".
///
/// Android: its own channel ("Good wish reminder") with Sitara's soft bowl tone and no vibration,
/// scheduled inexactly (it can arrive a few minutes late on a sleeping phone), so no exact-alarm
/// permission is needed. iPhone: the same bowl tone (sitara-bowl.caf in the app bundle).
class Reminder {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _id = 6001; // one good wish reminder at a time

  static Future<bool> _init() async {
    if (_ready) return true;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_sitara'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Sitara reminder: not available ($e)');
    }
    return _ready;
  }

  /// Asks for permission if needed, then schedules [body] at [startIso] (the hour's start, with its
  /// UTC offset). Returns false if the phone said no or the time has passed.
  static Future<bool> at(String startIso, {required String title, required String body}) async {
    final when = DateTime.parse(startIso).toUtc();
    if (!when.isAfter(DateTime.now().toUtc())) return false;
    if (!await _init()) return false;
    try {
      final allowed = defaultTargetPlatform == TargetPlatform.iOS
          ? await _plugin
              .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
              ?.requestPermissions(alert: true, sound: true)
          : await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission();
      if (allowed == false) return false;
      await _plugin.cancel(id: _id);
      await _plugin.zonedSchedule(
        id: _id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(when, tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'good_wish',
            'Good wish reminder',
            channelDescription: 'A reminder when Jupiter\'s hour starts, only when you ask for one.',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: 'ic_stat_sitara',
            sound: RawResourceAndroidNotificationSound('sitara_bowl'),
            enableVibration: false,
          ),
          iOS: DarwinNotificationDetails(sound: 'sitara-bowl.caf', presentSound: true, presentAlert: true),
        ),
      );
      return true;
    } catch (e) {
      debugPrint('Sitara reminder: not scheduled ($e)');
      return false;
    }
  }
}
