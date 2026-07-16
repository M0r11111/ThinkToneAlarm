import 'package:flutter/material.dart';

/// Days of week, Monday-first to match the design's weekday row.
enum Weekday { mon, tue, wed, thu, fri, sat, sun }

class Alarm {
  Alarm({
    required this.id,
    required this.time,
    required this.label,
    required this.days,
    this.enabled = true,
    this.soundEnabled = true,
    required this.sound,
    this.vibrationEnabled = false,
    required this.vibrationPattern,
    this.snoozeMinutes = 5,
    this.snoozeLimit = 3,
    this.snoozesLeft,
  });

  final String id;
  final TimeOfDay time;
  final String label;
  final Set<Weekday> days;
  bool enabled;
  bool soundEnabled;
  String sound;
  bool vibrationEnabled;
  String vibrationPattern;

  /// How long "Отложить" pushes the alarm forward.
  int snoozeMinutes;

  /// How many times the alarm may be snoozed before the only remaining
  /// option is to stop it for good.
  int snoozeLimit;

  /// Runtime countdown carried through the notification payload while the
  /// alarm is ringing/snoozed; null until the first fire.
  int? snoozesLeft;

  Map<String, dynamic> toJson() => {
    'id': id,
    'hour': time.hour,
    'minute': time.minute,
    'label': label,
    'days': days.map((d) => d.index).toList(),
    'enabled': enabled,
    'soundEnabled': soundEnabled,
    'sound': sound,
    'vibrationEnabled': vibrationEnabled,
    'vibrationPattern': vibrationPattern,
    'snoozeMinutes': snoozeMinutes,
    'snoozeLimit': snoozeLimit,
    'snoozesLeft': snoozesLeft,
  };

  factory Alarm.fromJson(Map<String, dynamic> json) => Alarm(
    id: json['id'] as String,
    time: TimeOfDay(hour: json['hour'] as int, minute: json['minute'] as int),
    label: json['label'] as String,
    days: (json['days'] as List).map((i) => Weekday.values[i as int]).toSet(),
    enabled: json['enabled'] as bool,
    soundEnabled: json['soundEnabled'] as bool,
    sound: json['sound'] as String,
    vibrationEnabled: json['vibrationEnabled'] as bool,
    vibrationPattern: json['vibrationPattern'] as String,
    snoozeMinutes: json['snoozeMinutes'] as int? ?? 5,
    snoozeLimit: json['snoozeLimit'] as int? ?? 3,
    snoozesLeft: json['snoozesLeft'] as int?,
  );
}
