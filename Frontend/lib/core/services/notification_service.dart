import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static const List<int> _reminderHours = [9, 11, 13, 15, 17, 19, 21];

  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));

    // Android settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const windowsSettings = WindowsInitializationSettings(
      appName: 'DermaCare',
      appUserModelId: 'Com.DermaCare.DermaCare',
      guid: 'e712ba23-19ec-4b99-b1ec-13dcb16e5e30',
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      windows: windowsSettings,
    );

    final initialized = await _notifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    if (initialized != true) {
      debugPrint('Failed to initialize notifications');
    }

    // Request permissions
    await _requestPermissions();
    _isInitialized = true;
  }

  Future<void> _requestPermissions() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();

    await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle notification tap - navigate to water tracking screen
    debugPrint('Notification tapped: ${response.payload}');
  }

  // Schedule daily water reminders (every 2 hours from 9 AM to 9 PM)
  Future<void> scheduleWaterReminders() async {
    await cancelAllReminders();

    for (var i = 0; i < _reminderHours.length; i++) {
      await _scheduleDailyNotification(
        id: i,
        hour: _reminderHours[i],
        minute: 0,
      );
    }
  }

  Future<void> _scheduleDailyNotification({
    required int id,
    required int hour,
    required int minute,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'water_reminder',
      'Water Reminders',
      channelDescription: 'Reminders to drink water throughout the day',
      importance: Importance.high,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      windows: WindowsNotificationDetails(),
    );

    // Get motivational messages
    final messages = _getMotivationalMessages();
    final message = messages[id % messages.length];
    AndroidScheduleMode scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final canScheduleExact =
        await android?.canScheduleExactNotifications() ?? true;
    if (!canScheduleExact) {
      scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    }

    await _notifications.zonedSchedule(
      id: id,
      title: '💧 Time to Hydrate!',
      body: message,
      scheduledDate: _nextInstanceOfTime(hour, minute),
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'water_reminder',
    );
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  List<String> _getMotivationalMessages() {
    return [
      'Stay hydrated for glowing skin! 🌟',
      'Your skin needs water. Drink up! 💦',
      'Hydration is the key to healthy skin! ✨',
      'Time for a water break! Keep that skin glowing! 🌊',
      'Don\'t forget to drink water! Your skin will thank you! 💧',
      'Healthy skin starts with hydration! Drink water now! 🥤',
      'Keep your skin fresh! Time to hydrate! 🌿',
    ];
  }

  // Show immediate notification (when glass is completed)
  Future<void> showGlassCompletedNotification(int glassNumber) async {
    const androidDetails = AndroidNotificationDetails(
      'water_achievement',
      'Water Achievements',
      channelDescription: 'Notifications for water drinking milestones',
      importance: Importance.high,
      priority: Priority.high,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      windows: WindowsNotificationDetails(),
    );

    await _notifications.show(
      id: 1000 + glassNumber,
      title: '🎉 Great Job!',
      body: 'You completed glass $glassNumber of 8! Keep it up!',
      notificationDetails: details,
    );
  }

  Future<void> showGoalReachedNotification(int dailyGoal) async {
    const androidDetails = AndroidNotificationDetails(
      'water_achievement',
      'Water Achievements',
      channelDescription: 'Notifications for water drinking milestones',
      importance: Importance.max,
      priority: Priority.max,
      enableVibration: true,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      windows: WindowsNotificationDetails(),
    );

    await _notifications.show(
      id: 2000,
      title: '🎉🎉 Amazing! Goal Reached! 🎉🎉',
      body: 'You reached your daily goal of $dailyGoal glasses! 💧✨',
      notificationDetails: details,
    );
  }

  Future<void> cancelAllReminders() async {
    for (var id = 0; id < _reminderHours.length; id++) {
      await _notifications.cancel(id: id);
    }
    await _notifications.cancelAll();
  }
}
