import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart' show onboardingSeenKey;
import '../theme/app_colors.dart';
import 'alarm_list_screen.dart';

/// First screen the user sees when opening the app for the very first time.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static Future<void> _onGetStarted(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(onboardingSeenKey, true);
    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AlarmListScreen()),
      );
    }
  }

  // Design frame is 375x812; illustration assets were exported at those
  // same design pixel dimensions, anchored to the frame edges shown below.
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _clockSize = Size(328, 335);
  static const _brainSize = Size(367, 376);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          // Scale off whichever axis is more constrained so the
          // illustrations never overlap the text or shrink to leave gaps
          // on aspect ratios that differ from the design frame.
          final scale = math.min(w / _designWidth, h / _designHeight);

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                top: 0,
                right: 0,
                width: _clockSize.width * scale,
                height: _clockSize.height * scale,
                child: Image.asset('assets/images/clock.png'),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                width: _brainSize.width * scale,
                height: _brainSize.height * scale,
                child: Image.asset('assets/images/brain.png'),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: Transform.translate(
                            offset: const Offset(0, 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Text(
                                  'МЫСЛЕННЫЙ СИГНАЛ ТРЕВОГИ',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                    color: AppColors.heading,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Think Tone Alarm - будильник с задачами для '
                                  'пробуждения разума. Решайте задачу, чтобы '
                                  'выключить будильник и плавно просыпаться.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 13.5,
                                    height: 1.5,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.body,
                                  ),
                                ),
                                const SizedBox(height: 28),
                                Center(
                                  child: ElevatedButton(
                                    onPressed: () => _onGetStarted(context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.accent,
                                      foregroundColor: Colors.black,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 48,
                                        vertical: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: const Text(
                                      'Начать',
                                      style: TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
