import 'package:flutter/material.dart';

import '../models/alarm.dart';
import '../theme/app_colors.dart';
import '../widgets/pill_toggle.dart';
import 'option_picker_screen.dart';

/// Screen for creating a new alarm or editing an existing one. Purely UI:
/// no ringtone picker, no scheduling - saving just hands an [Alarm] back
/// to the caller.
class AlarmEditScreen extends StatefulWidget {
  const AlarmEditScreen({super.key, this.initial});

  /// Null when creating a new alarm, non-null when editing one.
  final Alarm? initial;

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late int _hour = widget.initial?.time.hour ?? TimeOfDay.now().hour;
  late int _minute = widget.initial?.time.minute ?? TimeOfDay.now().minute;
  late final Set<Weekday> _days =
      widget.initial?.days.toSet() ??
      {Weekday.mon, Weekday.tue, Weekday.wed, Weekday.thu, Weekday.fri};
  late final _nameController = TextEditingController(
    text: widget.initial?.label ?? '',
  );
  late bool _soundEnabled = widget.initial?.soundEnabled ?? true;
  late bool _vibrationEnabled = widget.initial?.vibrationEnabled ?? false;
  late String _selectedSound = widget.initial?.sound ?? kAlarmSounds.keys.first;
  late String _selectedVibration =
      widget.initial?.vibrationPattern ?? kVibrationPatterns.keys.first;
  late int _snoozeMinutes = widget.initial?.snoozeMinutes ?? 5;
  late int _snoozeLimit = widget.initial?.snoozeLimit ?? 3;

  static const _dayLabels = {
    Weekday.mon: 'пн',
    Weekday.tue: 'вт',
    Weekday.wed: 'ср',
    Weekday.thu: 'чт',
    Weekday.fri: 'пт',
    Weekday.sat: 'сб',
    Weekday.sun: 'вс',
  };

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickSound() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => OptionPickerScreen(
          title: 'Звук будильника',
          options: kAlarmSounds.keys.toList(),
          selected: _selectedSound,
          previewAssets: kAlarmSounds,
        ),
      ),
    );
    if (result != null) {
      setState(() => _selectedSound = result);
    }
  }

  Future<void> _pickVibration() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => OptionPickerScreen(
          title: 'Вибрация',
          options: kVibrationPatterns.keys.toList(),
          selected: _selectedVibration,
          previewVibrations: kVibrationPatterns,
        ),
      ),
    );
    if (result != null) {
      setState(() => _selectedVibration = result);
    }
  }

  static String _snoozeLimitText(int count) {
    if (count == 1) return '1 раз';
    if (count >= 2 && count <= 4) return '$count раза';
    return '$count раз';
  }

  Future<void> _pickSnoozeInterval() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => OptionPickerScreen(
          title: 'Интервал отложить',
          options: [for (final m in kSnoozeIntervals) '$m минут'],
          selected: '$_snoozeMinutes минут',
        ),
      ),
    );
    if (result != null) {
      setState(() => _snoozeMinutes = int.parse(result.split(' ').first));
    }
  }

  Future<void> _pickSnoozeLimit() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => OptionPickerScreen(
          title: 'Повторы отложить',
          options: [for (final c in kSnoozeLimits) _snoozeLimitText(c)],
          selected: _snoozeLimitText(_snoozeLimit),
        ),
      ),
    );
    if (result != null) {
      setState(() => _snoozeLimit = int.parse(result.split(' ').first));
    }
  }

  void _toggleDay(Weekday day) {
    setState(() {
      if (_days.contains(day)) {
        _days.remove(day);
      } else {
        _days.add(day);
      }
    });
  }

  void _save() {
    final alarm = Alarm(
      id:
          widget.initial?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      time: TimeOfDay(hour: _hour, minute: _minute),
      label: _nameController.text,
      days: _days,
      enabled: widget.initial?.enabled ?? true,
      soundEnabled: _soundEnabled,
      sound: _selectedSound,
      vibrationEnabled: _vibrationEnabled,
      vibrationPattern: _selectedVibration,
      snoozeMinutes: _snoozeMinutes,
      snoozeLimit: _snoozeLimit,
    );
    Navigator.of(context).pop(alarm);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _TimePicker(
                              hour: _hour,
                              minute: _minute,
                              onHourChanged: (h) => setState(() => _hour = h),
                              onMinuteChanged: (m) =>
                                  setState(() => _minute = m),
                            ),
                            const SizedBox(height: 45),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 24,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: Weekday.values.map((day) {
                                        final active = _days.contains(day);
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: GestureDetector(
                                            onTap: () => _toggleDay(day),
                                            child: Text(
                                              _dayLabels[day]!,
                                              style: TextStyle(
                                                fontFamily: 'Montserrat',
                                                fontSize: 16,
                                                fontWeight: FontWeight.w400,
                                                color: active
                                                    ? AppColors.accent
                                                    : Colors.white,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 24),
                                    TextField(
                                      controller: _nameController,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 13,
                                        color: Colors.white,
                                      ),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        hintText: 'Название будильника',
                                        hintStyle: const TextStyle(
                                          fontFamily: 'Montserrat',
                                          fontSize: 13,
                                          color: AppColors.body,
                                        ),
                                        enabledBorder:
                                            const UnderlineInputBorder(
                                              borderSide: BorderSide(
                                                color: Color(0x1FFFFFFF),
                                              ),
                                            ),
                                        focusedBorder:
                                            const UnderlineInputBorder(
                                              borderSide: BorderSide(
                                                color: AppColors.accent,
                                              ),
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    _SettingRow(
                                      title: 'Звук будильника',
                                      value: _selectedSound,
                                      enabled: _soundEnabled,
                                      onTap: _pickSound,
                                      onToggle: () => setState(
                                        () => _soundEnabled = !_soundEnabled,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _SettingRow(
                                      title: 'Вибрация',
                                      value: _selectedVibration,
                                      enabled: _vibrationEnabled,
                                      onTap: _pickVibration,
                                      onToggle: () => setState(
                                        () => _vibrationEnabled =
                                            !_vibrationEnabled,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _SettingRow(
                                      title: 'Интервал отложить',
                                      value: '$_snoozeMinutes минут',
                                      onTap: _pickSnoozeInterval,
                                    ),
                                    const SizedBox(height: 24),
                                    _SettingRow(
                                      title: 'Повторы отложить',
                                      value: _snoozeLimitText(_snoozeLimit),
                                      onTap: _pickSnoozeLimit,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              width: double.infinity,
              height: 55,
              decoration: const BoxDecoration(
                color: AppColors.card,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x3F000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Отмена',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _save,
                    child: const Text(
                      'Сохранить',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimePicker extends StatelessWidget {
  const _TimePicker({
    required this.hour,
    required this.minute,
    required this.onHourChanged,
    required this.onMinuteChanged,
  });

  final int hour;
  final int minute;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _Wheel(itemCount: 24, initialItem: hour, onChanged: onHourChanged),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            ':',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 48,
              fontWeight: FontWeight.w400,
              color: Colors.white,
            ),
          ),
        ),
        _Wheel(itemCount: 60, initialItem: minute, onChanged: onMinuteChanged),
      ],
    );
  }
}

class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.itemCount,
    required this.initialItem,
    required this.onChanged,
  });

  final int itemCount;
  final int initialItem;
  final ValueChanged<int> onChanged;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  late int _selected = widget.initialItem;
  late final _controller = FixedExtentScrollController(
    initialItem: widget.initialItem,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 273,
      child: ListWheelScrollView.useDelegate(
        controller: _controller,
        itemExtent: 91,
        diameterRatio: 100,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (index) {
          // Dart's `%` returns a non-negative result when the divisor is
          // positive, so this also correctly wraps indices scrolled past
          // zero into negative raw positions.
          final value = index % widget.itemCount;
          setState(() => _selected = value);
          widget.onChanged(value);
        },
        childDelegate: ListWheelChildLoopingListDelegate(
          children: List.generate(widget.itemCount, (index) {
            final selected = index == _selected;
            return Center(
              child: Text(
                index.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 48,
                  fontWeight: FontWeight.w400,
                  color: selected ? Colors.white : AppColors.body,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.value,
    this.enabled = false,
    this.onToggle,
    this.onTap,
  });

  final String title;
  final String value;
  final bool enabled;

  /// Null hides the on/off pill - the row is then a pure picker row.
  final VoidCallback? onToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ),
        if (onToggle != null) PillToggle(enabled: enabled, onTap: onToggle!),
      ],
    );
  }
}
