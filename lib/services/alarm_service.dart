import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/task.dart';
import 'notification_service.dart';

const String _kPrefsTitlePrefix = 'alarm_title_';
const String _kPrefsTaskIdPrefix = 'alarm_taskid_';
const String _kPrefsCategoryPrefix = 'alarm_category_';

/// Top-level entry point invoked by android_alarm_manager_plus when an alarm
/// fires. Runs in a background isolate — no Riverpod, no BuildContext.
@pragma('vm:entry-point')
Future<void> alarmCallback(int alarmId) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final title = prefs.getString('$_kPrefsTitlePrefix$alarmId') ?? 'Task';
    final taskId = prefs.getString('$_kPrefsTaskIdPrefix$alarmId') ?? '';
    final categoryLabel = prefs.getString('$_kPrefsCategoryPrefix$alarmId');

    final plugin = FlutterLocalNotificationsPlugin();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await plugin.initialize(settings: settings);

    // Defensively (re)create the channel inside this isolate so the alarm
    // audio attributes are guaranteed even if the main isolate hasn't run.
    final androidImpl = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          'busy_bee_alarms_v2',
          'Task alarms',
          description:
              'Alarms for tasks. These wake the screen and play through DND.',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }

    final androidDetails = AndroidNotificationDetails(
      'busy_bee_alarms_v2',
      'Task alarms',
      channelDescription:
          'Alarms for tasks. These wake the screen and play through DND.',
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
      ticker: 'Time for: $title',
    );
    final details = NotificationDetails(android: androidDetails);
    await plugin.show(
      id: alarmId,
      title: 'Time for: $title',
      body: categoryLabel != null
          ? '$categoryLabel · You got this 🐝'
          : 'You got this 🐝',
      notificationDetails: details,
      payload: taskId,
    );
  } catch (e, st) {
    debugPrint('[AlarmCallback] failed: $e');
    debugPrint('$st');
  }
}

class AlarmService {
  AlarmService._();
  static final AlarmService instance = AlarmService._();

  static Future<void> init() async {
    await AndroidAlarmManager.initialize();
  }

  /// Stable int derived from a task id string. AlarmManager APIs only carry an
  /// int, so we hash the doc id deterministically.
  int alarmIdFor(String taskId) {
    var hash = 0;
    for (final c in taskId.codeUnits) {
      hash = (hash * 31 + c) & 0x7fffffff;
    }
    // Force into a comfortable positive range
    return hash == 0 ? 1 : hash;
  }

  Future<void> schedule(Task task) async {
    final at = task.alarmAt;
    if (at == null) return;
    if (at.isBefore(DateTime.now())) {
      debugPrint('[AlarmService] skip schedule — alarm is in the past');
      return;
    }
    final id = task.alarmId ?? alarmIdFor(task.id);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_kPrefsTitlePrefix$id', task.title);
    await prefs.setString('$_kPrefsTaskIdPrefix$id', task.id);
    if (task.categoryName != null) {
      final icon = task.categoryIcon ?? '';
      await prefs.setString(
        '$_kPrefsCategoryPrefix$id',
        '$icon ${task.categoryName}'.trim(),
      );
    } else {
      await prefs.remove('$_kPrefsCategoryPrefix$id');
    }

    final ok = await AndroidAlarmManager.oneShotAt(
      at,
      id,
      alarmCallback,
      exact: true,
      wakeup: true,
      allowWhileIdle: true,
      rescheduleOnReboot: true,
    );
    debugPrint(
      '[AlarmService] scheduled id=$id at=$at title="${task.title}" ok=$ok',
    );
  }

  Future<void> cancel(int alarmId) async {
    await AndroidAlarmManager.cancel(alarmId);
    await NotificationService.instance.cancel(alarmId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_kPrefsTitlePrefix$alarmId');
    await prefs.remove('$_kPrefsTaskIdPrefix$alarmId');
    await prefs.remove('$_kPrefsCategoryPrefix$alarmId');
    debugPrint('[AlarmService] cancelled id=$alarmId');
  }

  /// Cancel + reschedule (used when task time changes).
  Future<void> reschedule(Task task, {int? oldAlarmId}) async {
    final cancelId = oldAlarmId ?? task.alarmId ?? alarmIdFor(task.id);
    await cancel(cancelId);
    await schedule(task);
  }
}
