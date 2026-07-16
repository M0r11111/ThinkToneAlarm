import 'package:flutter/material.dart';

import '../models/alarm.dart';
import '../services/alarm_scheduler.dart';
import '../services/alarm_store.dart';
import '../theme/app_colors.dart';
import '../widgets/pill_toggle.dart';
import 'alarm_edit_screen.dart';
import 'settings_screen.dart';

/// Screen where the user sees their alarms, can enable/disable them and
/// delete the ones they no longer need. The list is persisted via
/// [AlarmStore] and every change is mirrored into real scheduled system
/// notifications via [AlarmScheduler].
class AlarmListScreen extends StatefulWidget {
  const AlarmListScreen({super.key});

  @override
  State<AlarmListScreen> createState() => _AlarmListScreenState();
}

class _AlarmListScreenState extends State<AlarmListScreen> {
  List<Alarm> _alarms = [];
  bool _loading = true;

  bool _selectionMode = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final alarms = await AlarmStore.load();
    setState(() {
      _alarms = alarms;
      _loading = false;
    });
  }

  Future<void> _persist() async {
    await AlarmStore.save(_alarms);
  }

  /// Scheduling talks to the OS and the notification plugin, either of
  /// which can throw (e.g. a corrupted stored sound/vibration key) - left
  /// unhandled, that silently leaves the alarm looking "on" in the list
  /// while never actually being registered with the system. Surface it
  /// instead of swallowing it.
  Future<void> _scheduleWithFeedback(Alarm alarm) async {
    try {
      await AlarmScheduler.scheduleAlarm(alarm);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось запланировать будильник: $e')),
        );
      }
    }
  }

  void _toggleAlarm(String id) {
    setState(() {
      final alarm = _alarms.firstWhere((a) => a.id == id);
      alarm.enabled = !alarm.enabled;
    });
    _persist();
    _scheduleWithFeedback(_alarms.firstWhere((a) => a.id == id));
  }

  void _deleteAlarm(String id) {
    final alarm = _alarms.firstWhere((a) => a.id == id);
    setState(() {
      _alarms.removeWhere((a) => a.id == id);
    });
    _persist();
    AlarmScheduler.cancelAlarm(alarm);
  }

  Future<void> _openCreate() async {
    final result = await Navigator.of(
      context,
    ).push<Alarm>(MaterialPageRoute(builder: (_) => const AlarmEditScreen()));
    if (result != null) {
      setState(() => _alarms.add(result));
      _persist();
      _scheduleWithFeedback(result);
    }
  }

  Future<void> _openEdit(Alarm alarm) async {
    final result = await Navigator.of(context).push<Alarm>(
      MaterialPageRoute(builder: (_) => AlarmEditScreen(initial: alarm)),
    );
    if (result != null) {
      setState(() {
        final index = _alarms.indexWhere((a) => a.id == alarm.id);
        if (index != -1) _alarms[index] = result;
      });
      _persist();
      _scheduleWithFeedback(result);
    }
  }

  void _enterSelectionMode() {
    setState(() => _selectionMode = true);
  }

  void _exitSelectionMode() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedIds.length == _alarms.length) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(_alarms.map((a) => a.id));
      }
    });
  }

  void _deleteSelected() {
    final removed = _alarms.where((a) => _selectedIds.contains(a.id));
    for (final alarm in removed) {
      AlarmScheduler.cancelAlarm(alarm);
    }
    setState(() {
      _alarms.removeWhere((a) => _selectedIds.contains(a.id));
      _selectionMode = false;
      _selectedIds.clear();
    });
    _persist();
  }

  void _setEnabledForSelected(bool enabled) {
    final changed = _alarms.where((a) => _selectedIds.contains(a.id)).toList();
    setState(() {
      for (final alarm in changed) {
        alarm.enabled = enabled;
      }
      _selectionMode = false;
      _selectedIds.clear();
    });
    _persist();
    for (final alarm in changed) {
      _scheduleWithFeedback(alarm);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top,
              left: 12,
              right: 12,
            ),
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
            child: SizedBox(
              height: 39,
              child: _selectionMode
                  ? Row(
                      children: [
                        IconButton(
                          onPressed: _exitSelectionMode,
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        TextButton(
                          onPressed: _toggleSelectAll,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            _selectedIds.length == _alarms.length
                                ? 'Снять всё'
                                : 'Выбрать всё',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Выбрано: ${_selectedIds.length}',
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          onPressed: _openCreate,
                          icon: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.white,
                            size: 20,
                          ),
                          color: AppColors.pill,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSelected: (value) {
                            if (value == 'edit') _enterSelectionMode();
                            if (value == 'settings') {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(
                                'Изменить',
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 11,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'settings',
                              child: Text(
                                'Настройки',
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 11,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
          Expanded(
            child: _loading
                ? const SizedBox()
                : _alarms.isEmpty
                ? Center(
                    child: Text(
                      'Будильников пока нет',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        color: AppColors.body,
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 21, 24, 24),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 45,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (final alarm in _alarms) ...[
                                if (alarm != _alarms.first)
                                  const SizedBox(height: 21),
                                Dismissible(
                                  key: ValueKey(alarm.id),
                                  direction: _selectionMode
                                      ? DismissDirection.none
                                      : DismissDirection.endToStart,
                                  background: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent.withValues(
                                        alpha: 0.85,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 24),
                                    child: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.white,
                                    ),
                                  ),
                                  onDismissed: (_) => _deleteAlarm(alarm.id),
                                  child: _AlarmCard(
                                    alarm: alarm,
                                    selectionMode: _selectionMode,
                                    selected: _selectedIds.contains(alarm.id),
                                    onToggle: () => _toggleAlarm(alarm.id),
                                    onTap: () => _selectionMode
                                        ? _toggleSelected(alarm.id)
                                        : _openEdit(alarm),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_selectionMode)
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
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => _setEnabledForSelected(true),
                    child: Text(
                      'Включить',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: _selectedIds.isEmpty
                            ? AppColors.body
                            : Colors.white,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => _setEnabledForSelected(false),
                    child: Text(
                      'Отключить',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: _selectedIds.isEmpty
                            ? AppColors.body
                            : Colors.white,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _selectedIds.isEmpty ? null : _deleteSelected,
                    child: Text(
                      'Удалить',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: _selectedIds.isEmpty
                            ? AppColors.body
                            : const Color(0xFFFF6B6B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.alarm,
    required this.selectionMode,
    required this.selected,
    required this.onToggle,
    required this.onTap,
  });

  final Alarm alarm;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  static const _dayLabels = {
    Weekday.mon: 'пн',
    Weekday.tue: 'вт',
    Weekday.wed: 'ср',
    Weekday.thu: 'чт',
    Weekday.fri: 'пт',
    Weekday.sat: 'сб',
    Weekday.sun: 'вс',
  };

  String get _timeText {
    final h = alarm.time.hour.toString().padLeft(2, '0');
    final m = alarm.time.minute.toString().padLeft(2, '0');
    return '$h : $m';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 89),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: selectionMode && selected
              ? Border.all(color: AppColors.accent, width: 1.5)
              : null,
          boxShadow: const [
            BoxShadow(
              color: Color(0x3F000000),
              blurRadius: 4,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (selectionMode) ...[
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? AppColors.accent : AppColors.body,
                size: 22,
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _timeText,
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 32,
                      fontWeight: FontWeight.w400,
                      color: AppColors.heading,
                    ),
                  ),
                  if (alarm.label.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      alarm.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final day in Weekday.values) ...[
                        if (day != Weekday.values.first)
                          const SizedBox(width: 8),
                        Text(
                          _dayLabels[day]!,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: alarm.days.contains(day)
                                ? AppColors.accent
                                : Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (!selectionMode)
              PillToggle(enabled: alarm.enabled, onTap: onToggle),
          ],
        ),
      ),
    );
  }
}
