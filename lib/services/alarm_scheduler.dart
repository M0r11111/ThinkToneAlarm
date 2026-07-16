import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/alarm.dart';
import '../models/alarm_options.dart';
import 'alarm_store.dart';

/// Schedules and cancels the system notifications that fire an alarm.
///
/// One [Alarm] can turn into several scheduled notifications - one per
/// selected weekday, each repeating weekly - or a single one-off
/// notification if no days are selected.
///
/// The notification itself carries the alarm sound (raw resource, alarm
/// audio stream) and vibration pattern, looping until dismissed via
/// FLAG_INSISTENT. That way the alarm audibly rings the moment it fires
/// whether the phone is locked (full-screen intent opens
/// AlarmRingingScreen) or actively in use (heads-up notification, tap to
/// open the screen); the ringing screen is only the control surface, sound
/// stops when the notification is cancelled.
class AlarmScheduler {
  AlarmScheduler._();

  static const _channelName = 'Будильники';

  /// Notification.FLAG_INSISTENT: repeat sound/vibration until the
  /// notification is cancelled or opened.
  static const _flagInsistent = 4;

  /// Slot index used for a non-repeating (no weekday selected) alarm.
  static const _oneOffSlot = 7;

  /// Slot index used for a snooze re-fire, kept separate from the 0-7
  /// weekday/one-off slots so snoozing doesn't get wiped out by unrelated
  /// re-scheduling of the base alarm.
  static const _snoozeSlot = 8;

  static final _plugin = FlutterLocalNotificationsPlugin();

  /// Native side (MainActivity): schedules a parallel AlarmManager alarm
  /// whose PendingIntent opens the activity directly at fire time. That's
  /// what brings AlarmRingingScreen up when the phone is unlocked and in
  /// use - the notification's full-screen intent only works over the lock
  /// screen (Android downgrades it to a heads-up otherwise). Requires the
  /// "Поверх других приложений" permission to work from the background.
  static const _native = MethodChannel('com.thinktone.thinktonealarm/native');

  static Future<void> _scheduleActivityAlarm(
    int id,
    tz.TZDateTime when,
    String payload,
  ) async {
    try {
      await _native.invokeMethod('scheduleActivityAlarm', {
        'id': id,
        'epochMillis': when.millisecondsSinceEpoch,
        'payload': payload,
      });
    } on PlatformException {
      // The notification path still rings the alarm.
    }
  }

  static Future<void> _cancelActivityAlarm(int id) async {
    try {
      await _native.invokeMethod('cancelActivityAlarm', {'id': id});
    } on PlatformException {
      // Nothing scheduled or channel unavailable - ignore.
    }
  }

  /// Sets up timezone data and permission requests. [onTap] fires with
  /// the tapped/launched notification's payload whenever the app is
  /// already running (foreground callback); cold starts are handled
  /// separately via [plugin.getNotificationAppLaunchDetails].
  static Future<void> init({
    required void Function(String? payload) onTap,
  }) async {
    tz_data.initializeTimeZones();
    final tzInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(tzInfo.identifier));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
      onDidReceiveBackgroundNotificationResponse: _onBackgroundResponse,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  static FlutterLocalNotificationsPlugin get plugin => _plugin;

  @pragma('vm:entry-point')
  static void _onBackgroundResponse(NotificationResponse response) {
    // No background-isolate work needed: a full-screen-intent notification
    // launches/resumes MainActivity itself, which is handled once the Dart
    // side is back up via getNotificationAppLaunchDetails or onTap above.
  }

  static int _notificationId(String alarmId, int slot) =>
      ((alarmId.hashCode & 0xFFFFF) * 10 + slot) & 0x7FFFFFFF;

  /// Sound and vibration live on the notification channel on Android 8+,
  /// so every distinct sound/vibration combination needs its own channel.
  static NotificationDetails _details(Alarm alarm) {
    final soundResource = alarmSoundResource(alarm.sound);
    final soundPart = alarm.soundEnabled ? soundResource : 'silent';
    final vibrationIndex = kVibrationPatterns.keys.toList().indexOf(
      alarm.vibrationPattern,
    );
    final vibrationPart = alarm.vibrationEnabled
        ? 'vib$vibrationIndex'
        : 'novib';
    final channelId = 'alarm_${soundPart}_$vibrationPart';

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        _channelName,
        channelDescription: 'Полноэкранные уведомления будильников',
        importance: Importance.max,
        priority: Priority.max,
        playSound: alarm.soundEnabled,
        sound: alarm.soundEnabled
            ? RawResourceAndroidNotificationSound(soundResource)
            : null,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: alarm.vibrationEnabled,
        vibrationPattern: alarm.vibrationEnabled
            ? Int64List.fromList(alarmVibrationPattern(alarm.vibrationPattern))
            : null,
        additionalFlags: Int32List.fromList(const [_flagInsistent]),
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        visibility: NotificationVisibility.public,
        ongoing: true,
        autoCancel: false,
      ),
    );
  }

  static Future<void> cancelAlarm(Alarm alarm) async {
    for (var slot = 0; slot <= _snoozeSlot; slot++) {
      final id = _notificationId(alarm.id, slot);
      await _plugin.cancel(id: id);
      await _cancelActivityAlarm(id);
    }
  }

  static Future<void> scheduleAlarm(Alarm alarm) async {
    await cancelAlarm(alarm);
    if (!alarm.enabled) return;

    final details = _details(alarm);

    final payload = jsonEncode(alarm.toJson());

    if (alarm.days.isEmpty) {
      final id = _notificationId(alarm.id, _oneOffSlot);
      final when = _nextOccurrence(alarm.time);
      await _plugin.zonedSchedule(
        id: id,
        title: alarm.label.isEmpty ? 'Будильник' : alarm.label,
        body: _timeText(alarm.time),
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        payload: payload,
      );
      await _scheduleActivityAlarm(id, when, payload);
      return;
    }

    for (final day in alarm.days) {
      final id = _notificationId(alarm.id, day.index);
      final when = _nextOccurrenceOfWeekday(day.index + 1, alarm.time);
      await _plugin.zonedSchedule(
        id: id,
        title: alarm.label.isEmpty ? 'Будильник' : alarm.label,
        body: _timeText(alarm.time),
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: payload,
      );
      await _scheduleActivityAlarm(id, when, payload);
    }
  }

  /// Cleans up after a fired alarm was stopped: removes the notification
  /// from the panel (which also stops its insistent sound/vibration) and
  /// restores the correct future state - weekly alarms get their next
  /// occurrences re-registered, one-off alarms are switched off in storage
  /// like a stock clock app would.
  static Future<void> dismissFired(Alarm alarm) async {
    await cancelAlarm(alarm);
    if (alarm.days.isNotEmpty && alarm.enabled) {
      await scheduleAlarm(alarm);
    } else {
      final alarms = await AlarmStore.load();
      final index = alarms.indexWhere((a) => a.id == alarm.id);
      if (index != -1) {
        alarms[index].enabled = false;
        await AlarmStore.save(alarms);
      }
    }
  }

  /// Re-fires this alarm once, [after] the given delay (used for snooze),
  /// without touching its regular weekly schedule. [alarm.snoozesLeft]
  /// should already be decremented by the caller so the payload carries
  /// the remaining count into the next ring.
  static Future<void> scheduleSnooze(Alarm alarm, Duration after) async {
    final id = _notificationId(alarm.id, _snoozeSlot);
    final when = tz.TZDateTime.now(tz.local).add(after);
    final payload = jsonEncode(alarm.toJson());
    await _plugin.zonedSchedule(
      id: id,
      title: alarm.label.isEmpty ? 'Будильник' : alarm.label,
      body: _timeText(alarm.time),
      scheduledDate: when,
      notificationDetails: _details(alarm),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      payload: payload,
    );
    await _scheduleActivityAlarm(id, when, payload);
  }

  static String _timeText(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  static tz.TZDateTime _nextOccurrence(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// [weekday] uses DateTime.weekday numbering: Monday = 1 ... Sunday = 7.
  static tz.TZDateTime _nextOccurrenceOfWeekday(int weekday, TimeOfDay time) {
    var scheduled = _nextOccurrence(time);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
