import 'package:flutter/material.dart';

import '../services/permissions_service.dart';
import '../theme/app_colors.dart';

/// Settings screen (opened from the alarm list's "Настройки" menu item)
/// gathering every permission the alarm needs to fire reliably, including
/// the OEM-specific ones (battery optimization, autostart) that stock
/// Android permission dialogs don't cover.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  bool _notifications = false;
  bool _exactAlarms = false;
  bool _batteryExempt = false;
  bool _overlay = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Statuses may change while the user is away in system settings -
    // re-check when they come back.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final notifications = await PermissionsService.notificationsEnabled();
    final exactAlarms = await PermissionsService.exactAlarmsAllowed();
    final batteryExempt =
        await PermissionsService.ignoringBatteryOptimizations();
    final overlay = await PermissionsService.canDrawOverlays();
    if (!mounted) return;
    setState(() {
      _notifications = notifications;
      _exactAlarms = exactAlarms;
      _batteryExempt = batteryExempt;
      _overlay = overlay;
    });
  }

  Future<void> _requestNotifications() async {
    await PermissionsService.requestNotifications();
    _refresh();
  }

  Future<void> _requestExactAlarms() async {
    await PermissionsService.requestExactAlarms();
    _refresh();
  }

  Future<void> _requestFullScreen() async {
    await PermissionsService.requestFullScreenIntent();
    _refresh();
  }

  Future<void> _requestBattery() async {
    await PermissionsService.requestIgnoreBatteryOptimizations();
  }

  Future<void> _openAutoStart() async {
    await PermissionsService.openAutoStartSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 24, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Настройки',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Разрешения',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.body,
                      ),
                    ),
                  ),
                  _PermissionCard(
                    title: 'Уведомления',
                    description:
                        'Без этого разрешения будильник не сможет показать '
                        'экран звонка.',
                    granted: _notifications,
                    onRequest: _requestNotifications,
                  ),
                  const SizedBox(height: 12),
                  _PermissionCard(
                    title: 'Точные будильники',
                    description:
                        'Позволяет срабатывать ровно в заданное время, '
                        'а не «примерно».',
                    granted: _exactAlarms,
                    onRequest: _requestExactAlarms,
                  ),
                  const SizedBox(height: 12),
                  _PermissionCard(
                    title: 'Полноэкранный будильник',
                    description:
                        'Показ будильника поверх заблокированного экрана '
                        '(Android 14+).',
                    granted: null,
                    onRequest: _requestFullScreen,
                  ),
                  const SizedBox(height: 12),
                  _PermissionCard(
                    title: 'Поверх других приложений',
                    description:
                        'Позволяет экрану будильника открываться, даже '
                        'когда телефон разблокирован и занят другим '
                        'приложением.',
                    granted: _overlay,
                    onRequest: () => PermissionsService.requestDrawOverlays(),
                  ),
                  const SizedBox(height: 12),
                  _PermissionCard(
                    title: 'Без ограничений батареи',
                    description:
                        'Система не будет усыплять приложение, и будильник '
                        'не пропустит своё время.',
                    granted: _batteryExempt,
                    onRequest: _requestBattery,
                  ),
                  const SizedBox(height: 12),
                  _PermissionCard(
                    title: 'Всплывающие окна в фоне',
                    description:
                        'Ключевое разрешение на OPPO/ColorOS: без него '
                        'экран будильника не появится сам, когда телефон '
                        'разблокирован. Откроется страница приложения — '
                        'зайди в «Разрешения» (или «Управление окнами») и '
                        'включи «Всплывающие окна в фоновом режиме».',
                    granted: null,
                    onRequest: () => PermissionsService.openAppSettings(),
                    buttonLabel: 'Открыть',
                  ),
                  const SizedBox(height: 12),
                  _PermissionCard(
                    title: 'Автозапуск',
                    description:
                        'На OPPO/ColorOS и похожих оболочках нужно вручную '
                        'разрешить автозапуск, иначе система убивает '
                        'будильник в фоне. Откроется системный экран — '
                        'найди Think Tone Alarm и включи переключатель.',
                    granted: null,
                    onRequest: _openAutoStart,
                    buttonLabel: 'Открыть',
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

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.title,
    required this.description,
    required this.granted,
    required this.onRequest,
    this.buttonLabel,
  });

  final String title;
  final String description;

  /// null = status can't be queried (vendor screens), so always show the
  /// action button without a checkmark.
  final bool? granted;
  final VoidCallback onRequest;
  final String? buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              if (granted == true)
                const Icon(
                  Icons.check_circle,
                  color: AppColors.accent,
                  size: 20,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 12,
              height: 1.4,
              color: AppColors.body,
            ),
          ),
          if (granted != true) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  buttonLabel ?? 'Разрешить',
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
