import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/alarm.dart';

/// Persists the alarm list across app restarts so scheduled system
/// notifications always match what's shown on screen.
class AlarmStore {
  AlarmStore._();

  static const _key = 'alarms';

  static Future<List<Alarm>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list.map((e) => Alarm.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> save(List<Alarm> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(alarms.map((a) => a.toJson()).toList());
    await prefs.setString(_key, raw);
  }
}
