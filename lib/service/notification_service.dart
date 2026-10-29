import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/models/notification_model.dart';


class NotificationService {

  NotificationService._();

  static final NotificationService instance =
  NotificationService._();


  final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();



  // ================= INITIALIZE =================

  Future<void> initialize() async {

    tz.initializeTimeZones();


    // ---------------------------------------------------
    // FIX: without this, tz.local defaults to UTC, which
    // caused all scheduled times to be off by your UTC
    // offset (e.g. 5:30 hrs early/late in IST).
    // ---------------------------------------------------
    try {
      final TimezoneInfo currentTimeZone =
      await FlutterTimezone.getLocalTimezone();

      tz.setLocalLocation(
        tz.getLocation(currentTimeZone.identifier),
      );
    } catch (e) {
      // Fallback: if timezone detection fails for any reason,
      // at least log it instead of silently scheduling in UTC.
      debugPrint('Could not detect local timezone, defaulting to UTC: $e');
    }


    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );


    const InitializationSettings settings =
    InitializationSettings(
      android: androidSettings,
    );


    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        debugPrint("Notification tapped");
      },
    );
  }




  // ================= PERMISSION =================

  Future<bool> requestPermission() async {

    final android =
    _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();


    if(android == null){
      return true;
    }


    return await android.requestNotificationsPermission() ?? false;

  }




  Future<bool> hasPermission() async {

    final android =
    _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();


    if(android == null){
      return true;
    }


    return await android.areNotificationsEnabled() ?? false;

  }




  // ================= SCHEDULE =================

  Future<void> scheduleTaskNotification({
    required int notificationId,
    required String title,
    required String body,
    required DateTime date,
    required TimeOfDay time,
  }) async {
    final taskTime = tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    final reminderTime = taskTime.subtract(
      const Duration(minutes: 5),
    );

    final now = tz.TZDateTime.now(tz.local);

    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'planify_tasks',
      'Task Reminders',
      channelDescription: 'Notifications for Planify tasks',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    // 5 minutes before
    if (reminderTime.isAfter(now)) {
      await _notifications.zonedSchedule(
        notificationId * 10,
        "Upcoming Task",
        "$title starts in 5 minutes",
        reminderTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );

      // FIX: store the ACTUAL scheduled fire time (reminderTime),
      // not DateTime.now(), so the bell screen can tell whether
      // this notification has actually been delivered yet.
      await DatabaseHelper.instance.insertNotification(
        NotificationModel(
          title: "Upcoming Task",
          body: "$title starts in 5 minutes",
          time: reminderTime.toIso8601String(),
        ),
      );
    }

    // At task time
    if (taskTime.isAfter(now)) {
      await _notifications.zonedSchedule(
        notificationId * 10 + 1,
        title,
        body.isEmpty ? "It's time for your task." : body,
        taskTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );

      // FIX: store the ACTUAL scheduled fire time (taskTime),
      // not DateTime.now().
      await DatabaseHelper.instance.insertNotification(
        NotificationModel(
          title: title,
          body: body.isEmpty ? "It's time for your task." : body,
          time: taskTime.toIso8601String(),
        ),
      );
    }
  }


  // ================= CANCEL =================


  Future<void> cancelNotification(int id) async {

    await _notifications.cancel(id);

  }




  Future<void> cancelTaskNotifications(int taskId) async {


    await _notifications.cancel(
      taskId * 10,
    );


    await _notifications.cancel(
      taskId * 10 + 1,
    );


  }




  Future<void> cancelAllNotifications() async {

    await _notifications.cancelAll();

  }

}