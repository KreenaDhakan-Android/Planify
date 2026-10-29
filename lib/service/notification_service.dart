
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

    try {
      final TimezoneInfo currentTimeZone =
      await FlutterTimezone.getLocalTimezone();

      tz.setLocalLocation(
        tz.getLocation(currentTimeZone.identifier),
      );

      debugPrint(
        "Notification timezone: ${tz.local.name}",
      );
    } catch (e) {
      debugPrint(
        'Could not detect local timezone, defaulting to UTC: $e',
      );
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
      onDidReceiveNotificationResponse:
          (NotificationResponse response) async {
        debugPrint("Notification tapped");
      },
    );
  }

  // ================= PERMISSION =================

  Future<bool> requestPermission() async {
    final android =
    _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) {
      return true;
    }

    final notificationGranted =
        await android.requestNotificationsPermission() ?? false;

    if (!notificationGranted) {
      debugPrint("Notification permission denied");
      return false;
    }

    await ensureExactAlarmPermission();

    return notificationGranted;
  }

  Future<bool> hasPermission() async {
    final android =
    _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) {
      return true;
    }

    return await android.areNotificationsEnabled() ?? false;
  }

  // ================= EXACT ALARM PERMISSION =================

  Future<bool> ensureExactAlarmPermission() async {
    final android =
    _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) {
      return true;
    }

    final canSchedule =
        await android.canScheduleExactNotifications() ?? false;

    if (canSchedule) {
      return true;
    }

    debugPrint("Requesting exact alarm permission");

    await android.requestExactAlarmsPermission();

    final granted =
        await android.canScheduleExactNotifications() ?? false;

    if (!granted) {
      debugPrint("Exact alarm permission not granted");
    }

    return granted;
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

    debugPrint("Current time: $now");
    debugPrint("Task time: $taskTime");
    debugPrint("Reminder time: $reminderTime");

    if (!taskTime.isAfter(now)) {
      debugPrint(
        "Task time has already passed. Notification not scheduled.",
      );
      return;
    }

    final exactAlarmGranted =
    await ensureExactAlarmPermission();

    if (!exactAlarmGranted) {
      throw StateError(
        "Exact alarm permission is required to schedule task reminders.",
      );
    }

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

    // ================= 5 MINUTES BEFORE =================

    if (reminderTime.isAfter(now)) {
      await _notifications.zonedSchedule(
        notificationId * 10,
        "Upcoming Task",
        "$title starts in 5 minutes",
        reminderTime,
        details,
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );

      debugPrint(
        "5-minute reminder scheduled for $reminderTime",
      );

      await DatabaseHelper.instance.insertNotification(
        NotificationModel(
          title: "Upcoming Task",
          body: "$title starts in 5 minutes",
          time: reminderTime.toIso8601String(),
        ),
      );
    } else {
      debugPrint(
        "5-minute reminder time already passed.",
      );
    }

    // ================= AT TASK TIME =================

    if (taskTime.isAfter(now)) {
      await _notifications.zonedSchedule(
        notificationId * 10 + 1,
        title,
        body.isEmpty ? "It's time for your task." : body,
        taskTime,
        details,
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );

      debugPrint(
        "Task notification scheduled for $taskTime",
      );

      await DatabaseHelper.instance.insertNotification(
        NotificationModel(
          title: title,
          body: body.isEmpty
              ? "It's time for your task."
              : body,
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
