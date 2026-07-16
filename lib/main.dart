import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/alarm_list_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/app_init.dart';

const onboardingSeenKey = 'onboarding_seen';

final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final onboardingSeen = prefs.getBool(onboardingSeenKey) ?? false;

  await AppInit.run();

  runApp(ThinkToneAlarmApp(onboardingSeen: onboardingSeen));

  WidgetsBinding.instance.addPostFrameCallback((_) {
    AppInit.deliverPendingAlarm();
  });
}

class ThinkToneAlarmApp extends StatelessWidget {
  const ThinkToneAlarmApp({super.key, required this.onboardingSeen});

  final bool onboardingSeen;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Think Tone Alarm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Montserrat',
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: onboardingSeen
          ? const AlarmListScreen()
          : const OnboardingScreen(),
    );
  }
}
