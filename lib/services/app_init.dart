import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart' show navigatorKey;
import '../models/alarm.dart';
import '../screens/alarm_ringing_screen.dart';
import 'alarm_scheduler.dart';

const _nativeChannel = MethodChannel('com.thinktone.thinktonealarm/native');

/// One-time app startup work: notification/exact-alarm plugin setup, and
/// picking up an alarm that launched the app before Dart was ready to
/// react to it. Awaited in main() before runApp(), while the OS's default
/// launch splash is still on screen.
class AppInit {
  AppInit._();

  static String? _deferredPayload;
  static bool _deferredExitOnDismiss = false;
  static final Set<String> _ringingAlarmIds = {};

  static Future<void> run() async {
    await AlarmScheduler.init(onTap: _openRingingScreenFromPayload);

    // Fired by MainActivity when the native AlarmManager activity-alarm
    // brings us to the foreground while the Dart side is already running
    // (the phone-unlocked case, where full-screen intents don't fire).
    _nativeChannel.setMethodCallHandler((call) async {
      if (call.method == 'alarmFired') {
        _openRingingScreenFromPayload(
          call.arguments as String?,
          exitAppOnDismiss: true,
        );
      }
      return null;
    });

    final launchDetails = await AlarmScheduler.plugin
        .getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _deferredPayload = launchDetails!.notificationResponse?.payload;
      _deferredExitOnDismiss = true;
    }

    // The activity may have been cold-started by the native activity-alarm
    // before this Dart code was listening - collect that payload too.
    if (_deferredPayload == null) {
      try {
        final pending = await _nativeChannel.invokeMethod<String>(
          'takePendingAlarmPayload',
        );
        if (pending != null) {
          _deferredPayload = pending;
          _deferredExitOnDismiss = true;
        }
      } on PlatformException {
        // Channel unavailable - nothing pending.
      }
    }
  }

  /// Call once the home screen is up, so a cold-start-by-alarm has
  /// somewhere to push the ringing screen onto.
  static void deliverPendingAlarm() {
    final payload = _deferredPayload;
    _deferredPayload = null;
    if (payload != null) {
      _openRingingScreenFromPayload(
        payload,
        exitAppOnDismiss: _deferredExitOnDismiss,
      );
    }
  }

  static void _openRingingScreenFromPayload(
    String? payload, {
    bool exitAppOnDismiss = false,
  }) {
    if (payload == null) return;
    final alarm = Alarm.fromJson(jsonDecode(payload) as Map<String, dynamic>);
    if (!_ringingAlarmIds.add(alarm.id)) return;
    navigatorKey.currentState
        ?.push(
          MaterialPageRoute(
            builder: (_) => AlarmRingingScreen(
              alarm: alarm,
              exitAppOnDismiss: exitAppOnDismiss,
            ),
          ),
        )
        .whenComplete(() => _ringingAlarmIds.remove(alarm.id));
  }
}
