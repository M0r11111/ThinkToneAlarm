import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/alarm.dart';
import '../services/alarm_audio.dart';
import '../services/alarm_scheduler.dart';
import '../theme/app_colors.dart';
import 'math_challenge_screen.dart';

/// Shown full-screen when an alarm fires. The fired notification itself
/// carries the looping sound/vibration (see AlarmScheduler), so this
/// screen is the control surface: slide the knob left to stop ("Отмена")
/// - which requires solving a math problem first, see
/// MathChallengeScreen - or right to snooze ("Отложить"), which fires
/// immediately with no challenge. The sound only stops once the
/// notification is actually cancelled. Layout follows Экран4: alarm-clock
/// illustration, the time in large digits, and the slider pill.
class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({
    super.key,
    required this.alarm,
    this.exitAppOnDismiss = false,
  });

  final Alarm alarm;

  /// True when the alarm itself launched the app (full-screen intent over
  /// the lock screen): dismissing should close the app entirely instead of
  /// leaving the alarm list on screen.
  final bool exitAppOnDismiss;

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen> {
  bool _resolved = false;

  /// Remaining snoozes: carried through notification payloads between
  /// re-fires, starting from the alarm's configured limit.
  late final int _snoozesLeft =
      widget.alarm.snoozesLeft ?? widget.alarm.snoozeLimit;

  bool get _canSnooze => _snoozesLeft > 0;

  @override
  void initState() {
    super.initState();
    // The notification rings on the dedicated alarm stream; force it to
    // full volume while this screen is up, restore on dismiss.
    AlarmAudio.maxVolume();
  }

  void _close() {
    if (widget.exitAppOnDismiss) {
      SystemNavigator.pop();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _stop() async {
    if (_resolved) return;
    _resolved = true;
    // However this plays out, the user just solved the challenge to get
    // here - never leave them stuck on the ringing screen with no way out
    // even if cancelling the notification throws.
    try {
      await AlarmAudio.restoreVolume();
      await AlarmScheduler.dismissFired(widget.alarm);
    } finally {
      _close();
    }
  }

  /// Slide-to-stop doesn't stop anything by itself: it only gates access
  /// to the math challenge. The alarm keeps ringing regardless of what
  /// happens on that screen, until it reports back that the user actually
  /// solved the problem.
  Future<void> _requestStop() async {
    final solved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const MathChallengeScreen()),
    );
    if (solved == true) {
      await _stop();
    }
  }

  Future<void> _snooze() async {
    if (_resolved || !_canSnooze) return;
    _resolved = true;
    try {
      await AlarmAudio.restoreVolume();
      await AlarmScheduler.dismissFired(widget.alarm);
      widget.alarm.snoozesLeft = _snoozesLeft - 1;
      await AlarmScheduler.scheduleSnooze(
        widget.alarm,
        Duration(minutes: widget.alarm.snoozeMinutes),
      );
    } finally {
      _close();
    }
  }

  String get _timeText {
    final h = widget.alarm.time.hour.toString().padLeft(2, '0');
    final m = widget.alarm.time.minute.toString().padLeft(2, '0');
    return '$h : $m';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF575757),
        body: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: SafeArea(
            // Vertical rhythm matches the 375x812 design frame:
            // illustration top at 163, time at ~452, pill at 585.
            child: Column(
              children: [
                const Spacer(flex: 163),
                Image.asset(
                  'assets/images/alarm_ring.png',
                  width: 216,
                  height: 216,
                ),
                const Spacer(flex: 73),
                if (widget.alarm.label.isNotEmpty) ...[
                  Text(
                    widget.alarm.label,
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  _timeText,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 48,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
                const Spacer(flex: 87),
                _SlideControl(
                  onStop: _requestStop,
                  onSnooze: _canSnooze ? _snooze : null,
                ),
                const Spacer(flex: 175),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideControl extends StatefulWidget {
  const _SlideControl({required this.onStop, required this.onSnooze});

  final Future<void> Function() onStop;

  /// Null when the alarm has run out of snoozes - the right side is
  /// hidden and only stopping remains.
  final VoidCallback? onSnooze;

  @override
  State<_SlideControl> createState() => _SlideControlState();
}

class _SlideControlState extends State<_SlideControl> {
  static const _pillHeight = 52.0;
  static const _knobSize = 40.0;

  double _dragX = 0;

  @override
  Widget build(BuildContext context) {
    final canSnooze = widget.onSnooze != null;

    return Padding(
      // 60px side insets on the 375 design frame.
      padding: const EdgeInsets.symmetric(horizontal: 60),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth;
          final maxOffset = (pillWidth - _knobSize) / 2 - 6;

          return Container(
            width: pillWidth,
            height: _pillHeight,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(_pillHeight / 2),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 25),
                    child: Text(
                      'Отмена',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (canSnooze)
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: EdgeInsets.only(right: 19),
                      child: Text(
                        'Отложить',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  transform: Matrix4.translationValues(_dragX, 0, 0),
                  child: GestureDetector(
                    onHorizontalDragUpdate: (details) {
                      setState(() {
                        final upper = canSnooze ? maxOffset : 0.0;
                        _dragX = (_dragX + details.delta.dx).clamp(
                          -maxOffset,
                          upper,
                        );
                      });
                    },
                    onHorizontalDragEnd: (_) async {
                      final threshold = maxOffset * 0.7;
                      if (_dragX <= -threshold) {
                        await widget.onStop();
                        // Still here means the challenge wasn't solved -
                        // snap the knob back to center.
                        if (mounted) setState(() => _dragX = 0);
                      } else if (canSnooze && _dragX >= threshold) {
                        widget.onSnooze!();
                      } else {
                        setState(() => _dragX = 0);
                      }
                    },
                    child: Container(
                      width: _knobSize,
                      height: _knobSize,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
