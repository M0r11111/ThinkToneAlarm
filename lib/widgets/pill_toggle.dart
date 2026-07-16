import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Custom on/off pill used across the app (alarm list, alarm edit): a
/// rounded track with a "вкл"/"выкл" label and a colored dot that sits on
/// whichever side matches the current state.
class PillToggle extends StatelessWidget {
  const PillToggle({super.key, required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 13,
      height: 13,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: enabled ? AppColors.accent : Colors.white,
      ),
    );

    final label = Text(
      enabled ? 'вкл' : 'выкл',
      style: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 10,
        fontWeight: FontWeight.w400,
        color: Colors.white,
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 58,
        height: 25,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.pill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: enabled ? [label, dot] : [dot, label],
        ),
      ),
    );
  }
}
