import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

class PermissionStatusSnapshot {
  const PermissionStatusSnapshot({
    required this.notifications,
    required this.exactAlarms,
    required this.fullScreenIntent,
    required this.batteryUnrestricted,
  });

  final bool notifications;
  final bool exactAlarms;
  final bool fullScreenIntent;
  final bool batteryUnrestricted;

  bool get allGranted =>
      notifications && exactAlarms && fullScreenIntent && batteryUnrestricted;
}

class PermissionsService {
  PermissionsService._();
  static final PermissionsService instance = PermissionsService._();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

  Future<PermissionStatusSnapshot> check() async {
    final android = _android;
    bool notifications = true;
    bool exact = true;
    bool fullScreen = true;
    if (android != null) {
      try {
        notifications = (await android.areNotificationsEnabled()) ?? false;
      } catch (_) {}
      try {
        exact = (await android.canScheduleExactNotifications()) ?? false;
      } catch (_) {}
      // No reliable cross-version API to *check* full-screen-intent state, so
      // default to "granted" optimistically. The Grant button still works
      // and routes to the OS prompt / Settings.
      fullScreen = true;
    }
    bool battery = true;
    try {
      battery = await ph.Permission.ignoreBatteryOptimizations.isGranted;
    } catch (_) {}
    return PermissionStatusSnapshot(
      notifications: notifications,
      exactAlarms: exact,
      fullScreenIntent: fullScreen,
      batteryUnrestricted: battery,
    );
  }

  Future<bool> requestNotifications() async {
    final android = _android;
    if (android == null) return true;
    try {
      return (await android.requestNotificationsPermission()) ?? false;
    } catch (e) {
      debugPrint('[Permissions] notification request failed: $e');
      return false;
    }
  }

  Future<bool> requestExactAlarms() async {
    final android = _android;
    if (android == null) return true;
    try {
      return (await android.requestExactAlarmsPermission()) ?? false;
    } catch (e) {
      debugPrint('[Permissions] exact alarms request failed: $e');
      return false;
    }
  }

  Future<bool> requestFullScreenIntent() async {
    final android = _android;
    if (android == null) return true;
    try {
      return (await android.requestFullScreenIntentPermission()) ?? false;
    } catch (e) {
      debugPrint('[Permissions] full-screen intent request failed: $e');
      return false;
    }
  }

  Future<bool> requestBatteryUnrestricted() async {
    try {
      final result = await ph.Permission.ignoreBatteryOptimizations.request();
      return result.isGranted;
    } catch (e) {
      debugPrint('[Permissions] battery request failed: $e');
      return false;
    }
  }

  Future<void> openAppSettings() async {
    try {
      await ph.openAppSettings();
    } catch (e) {
      debugPrint('[Permissions] open settings failed: $e');
    }
  }
}
