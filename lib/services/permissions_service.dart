import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'alarm_scheduler.dart';

/// Checks and requests every permission the alarm needs to reliably fire:
/// notifications, exact alarms, full-screen intent, battery-optimization
/// exemption, and the vendor-specific autostart toggle (OPPO/ColorOS etc.,
/// which has no queryable status - we can only open its settings screen).
class PermissionsService {
  PermissionsService._();

  static const _channel = MethodChannel('com.thinktone.thinktonealarm/native');

  static AndroidFlutterLocalNotificationsPlugin? get _android => AlarmScheduler
      .plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  // -- Notifications ---------------------------------------------------

  static Future<bool> notificationsEnabled() async =>
      await _android?.areNotificationsEnabled() ?? false;

  static Future<bool> requestNotifications() async =>
      await _android?.requestNotificationsPermission() ?? false;

  // -- Exact alarms -----------------------------------------------------

  static Future<bool> exactAlarmsAllowed() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  static Future<bool> requestExactAlarms() async =>
      await _android?.requestExactAlarmsPermission() ?? false;

  // -- Full-screen intent (Android 14+) ----------------------------------

  static Future<bool> requestFullScreenIntent() async =>
      await _android?.requestFullScreenIntentPermission() ?? false;

  // -- Battery optimization ----------------------------------------------

  static Future<bool> ignoringBatteryOptimizations() async {
    try {
      return await _channel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          ) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } on PlatformException {
      // Settings screen unavailable on this build; nothing else we can do.
    }
  }

  // -- Display over other apps --------------------------------------------

  static Future<bool> canDrawOverlays() async {
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> requestDrawOverlays() async {
    try {
      await _channel.invokeMethod('requestDrawOverlays');
    } on PlatformException {
      // Settings screen unavailable; nothing else we can do.
    }
  }

  // -- Vendor autostart ---------------------------------------------------

  static Future<void> openAutoStartSettings() async {
    try {
      await _channel.invokeMethod('openAutoStartSettings');
    } on PlatformException {
      // Ignore - the fallback inside the native side already tried the
      // app details screen.
    }
  }

  // -- App details (for OEM-only toggles like background pop-ups) ---------

  static Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod('openAppSettings');
    } on PlatformException {
      // Settings screen unavailable; nothing else we can do.
    }
  }
}
