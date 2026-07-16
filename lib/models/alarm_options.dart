/// Alarm ringtones bundled with the app. Display name -> asset path; the
/// same file must also exist in android/app/src/main/res/raw/ (same base
/// name) because the fired notification plays it as a raw resource.
const Map<String, String> kAlarmSounds = {
  'Классический': 'assets/sounds/klasicheski.mp3',
  'Утренний звонок': 'assets/sounds/ringer_morning.mp3',
  'Айфоновский звонок': 'assets/sounds/iphonski_zvonok.mp3',
  'Хозяин, проснись!': 'assets/sounds/hozyan_prosnis.mp3',
  'Пищалка': 'assets/sounds/squeaky.mp3',
  'Вууп-вууп': 'assets/sounds/whoooop.mp3',
  'Пожарная тревога': 'assets/sounds/vnimanie_pozharnaya_trevoga.mp3',
  'Экстрим будильник': 'assets/sounds/ekstrim_budilnik_v2.mp3',
};

/// Android raw resource name (`res/raw/{name}.mp3`) for a sound key.
String alarmSoundResource(String soundKey) {
  final asset = kAlarmSounds[soundKey] ?? kAlarmSounds.values.first;
  final fileName = asset.split('/').last;
  return fileName.substring(0, fileName.lastIndexOf('.'));
}

/// Standard named vibration patterns. Android has no public API exposing
/// the stock Clock app's built-in patterns, so these are app-defined
/// millisecond on/off sequences, matching the kind of options most
/// third-party alarm apps offer.
const Map<String, List<int>> kVibrationPatterns = {
  'Классическая': [0, 400, 200, 400],
  'Двойной пульс': [0, 150, 100, 150, 300],
  'Долгий сигнал': [0, 800],
  'Нарастающая': [0, 100, 100, 200, 100, 300],
  'SOS': [
    0,
    100,
    100,
    100,
    100,
    100,
    300,
    300,
    100,
    300,
    100,
    300,
    300,
    100,
    100,
    100,
    100,
    100,
  ],
};

/// Vibration pattern for a key, falling back to the first pattern if the
/// key isn't found (e.g. stale stored data referencing a removed pattern).
List<int> alarmVibrationPattern(String key) =>
    kVibrationPatterns[key] ?? kVibrationPatterns.values.first;

/// Snooze interval choices, minutes.
const List<int> kSnoozeIntervals = [5, 10, 15, 20, 25, 30];

/// How many times the alarm may be snoozed before it can only be stopped.
const List<int> kSnoozeLimits = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
