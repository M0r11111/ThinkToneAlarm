import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';

/// Routes alarm playback to Android's dedicated ALARM audio stream (so the
/// phone's media/ring volume doesn't matter) and force-maxes that stream's
/// volume while the alarm rings, restoring the previous level afterwards.
class AlarmAudio {
  AlarmAudio._();

  static const _channel = MethodChannel('com.thinktone.thinktonealarm/native');

  static int? _previousVolume;

  /// Configures the global audio session so just_audio output carries
  /// USAGE_ALARM attributes. Call once before playing.
  static Future<void> useAlarmStream() async {
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.sonification,
          usage: AndroidAudioUsage.alarm,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransient,
      ),
    );
  }

  static Future<void> maxVolume() async {
    try {
      _previousVolume = await _channel.invokeMethod<int>('setMaxAlarmVolume');
    } on PlatformException {
      _previousVolume = null;
    }
  }

  static Future<void> restoreVolume() async {
    final previous = _previousVolume;
    _previousVolume = null;
    if (previous == null) return;
    try {
      await _channel.invokeMethod('setAlarmVolume', previous);
    } on PlatformException {
      // Leave the stream as is - worst case it stays at max, which is the
      // safe direction for an alarm app.
    }
  }
}
