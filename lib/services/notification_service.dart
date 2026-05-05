import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  // Bumped to v2 because channel sound/importance settings are locked once
  // a channel is created. New channel id = OS treats it as a fresh channel
  // and respects the new alarm-stream audio attributes.
  static const _alarmChannelId = 'busy_bee_alarms_v2';
  static const _alarmChannelName = 'Task alarms';
  static const _alarmChannelDescription =
      'Alarms for tasks. These wake the screen and play through DND.';

  String? pendingTaskIdFromLaunch;

  Future<void> init({
    required void Function(String taskId) onAlarmTapped,
  }) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;
        onAlarmTapped(payload);
      },
    );

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          _alarmChannelId,
          _alarmChannelName,
          description: _alarmChannelDescription,
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );

      await androidImpl.requestNotificationsPermission();
      await androidImpl.requestExactAlarmsPermission();
      try {
        await androidImpl.requestFullScreenIntentPermission();
      } catch (_) {
        // method may not exist on older plugin versions; ignore
      }
    }

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      pendingTaskIdFromLaunch =
          launchDetails!.notificationResponse?.payload;
    }
  }

  Future<void> showAlarm({
    required int notificationId,
    required String taskId,
    required String taskTitle,
    String? categoryLabel,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      _alarmChannelId,
      _alarmChannelName,
      channelDescription: _alarmChannelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      fullScreenIntent: true,
      visibility: NotificationVisibility.public,
      ongoing: true,
      autoCancel: false,
      enableVibration: true,
      playSound: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      ticker: 'Time for: $taskTitle',
    );
    final details = NotificationDetails(android: androidDetails);
    try {
      await _plugin.show(
        id: notificationId,
        title: 'Time for: $taskTitle',
        body: categoryLabel != null
            ? '$categoryLabel · You got this 🐝'
            : 'You got this 🐝',
        notificationDetails: details,
        payload: taskId,
      );
    } catch (e) {
      debugPrint('[Notifications] showAlarm failed: $e');
    }
  }

  Future<void> cancel(int notificationId) async {
    await _plugin.cancel(id: notificationId);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
