import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:kriva_zgrada/data/reminders.dart';

/// Shows reminders as phone notifications. An interface, like
/// ScheduleCache: the app uses [LocalReminderService], tests a fake.
abstract interface class ReminderService {
  /// Asks the student once (Android 13+, iOS). true = allowed.
  Future<bool> requestPermission();

  /// Removes every scheduled reminder and schedules [reminders] instead.
  Future<void> replaceAll(List<Reminder> reminders);
}

class LocalReminderService implements ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // Android groups notifications into "channels" the user can mute
  // separately in the phone's settings.
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'class_reminders',
      'Podsjetnici na nastavu',
      channelDescription: 'Obavijest prije svakog tvog termina',
      importance: Importance.high,
      priority: Priority.high,
      // The small icon (the building and pin, white) is tinted in the app
      // icon's navy (AppColors.logoNavy).
      color: Color(0xFF12294D),
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _init() async {
    if (_ready) return;
    // The time zone database is needed to schedule at an exact moment.
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        // res/drawable/ic_notification.xml: the logo's calendar, as a vector.
        android: AndroidInitializationSettings('ic_notification'),
        // Don't ask at startup – only when the student turns reminders on.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      // Android 13+ shows the "Allow notifications?" prompt; older versions
      // just say whether notifications are turned on.
      return await android.requestNotificationsPermission() ?? false;
    }
    if (ios != null) {
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    await _init();
    await _plugin.cancelAll();
    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        // An exact moment in UTC, so the phone's time zone doesn't matter.
        scheduledDate: tz.TZDateTime.from(reminder.at.toUtc(), tz.UTC),
        notificationDetails: _details,
        // "Inexact" needs no special permission; Android may show it a
        // minute or so late to save battery – fine for a reminder.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
