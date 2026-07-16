import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:vibration/vibration.dart';

import '../theme/app_colors.dart';

export '../models/alarm_options.dart';

/// Generic named-option picker used for the sound, vibration and snooze
/// rows on the alarm edit screen: a titled list of cards with the current
/// selection highlighted.
///
/// Without [previewAssets]/[previewVibrations], tapping an option returns
/// it immediately. With one of them set (option name -> audio asset path,
/// or option name -> vibration pattern), tapping selects the option and
/// plays its preview - audio via just_audio, vibration via the device's
/// own system vibrator (the `vibration` plugin, which talks to whichever
/// vibration API the running Android version actually supports); the
/// selection is returned when the user leaves the screen via the back
/// arrow or system back.
class OptionPickerScreen extends StatefulWidget {
  const OptionPickerScreen({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    this.previewAssets,
    this.previewVibrations,
  });

  final String title;
  final List<String> options;
  final String selected;
  final Map<String, String>? previewAssets;
  final Map<String, List<int>>? previewVibrations;

  @override
  State<OptionPickerScreen> createState() => _OptionPickerScreenState();
}

class _OptionPickerScreenState extends State<OptionPickerScreen> {
  late String _selected = widget.selected;
  AudioPlayer? _player;

  bool get _previewMode =>
      widget.previewAssets != null || widget.previewVibrations != null;

  @override
  void dispose() {
    _player?.dispose();
    if (widget.previewVibrations != null) {
      Vibration.cancel();
    }
    super.dispose();
  }

  Future<void> _playPreview(String option) async {
    final asset = widget.previewAssets?[option];
    if (asset != null) {
      try {
        _player ??= AudioPlayer();
        await _player!.stop();
        await _player!.setAsset(asset);
        await _player!.play();
      } catch (_) {
        // A broken asset shouldn't break selection.
      }
      return;
    }

    final pattern = widget.previewVibrations?[option];
    if (pattern != null) {
      try {
        await Vibration.cancel();
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator) {
          await Vibration.vibrate(pattern: pattern);
        }
      } catch (_) {
        // No vibrator, or the platform call failed - selection still works.
      }
    }
  }

  void _onOptionTap(String option) {
    if (_previewMode) {
      setState(() => _selected = option);
      _playPreview(option);
    } else {
      setState(() => _selected = option);
      Navigator.of(context).pop(option);
    }
  }

  void _leave() {
    Navigator.of(context).pop(_previewMode ? _selected : null);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 24, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _leave,
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.title,
                      style: const TextStyle(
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
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  itemCount: widget.options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final option = widget.options[index];
                    final isSelected = option == _selected;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _onOptionTap(option),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            if (_previewMode) ...[
                              Icon(
                                widget.previewVibrations != null
                                    ? (isSelected
                                          ? Icons.vibration
                                          : Icons.smartphone)
                                    : (isSelected
                                          ? Icons.volume_up
                                          : Icons.play_circle_outline),
                                color: isSelected
                                    ? AppColors.accent
                                    : AppColors.body,
                                size: 20,
                              ),
                              const SizedBox(width: 14),
                            ],
                            Expanded(
                              child: Text(
                                option,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: isSelected
                                      ? AppColors.accent
                                      : Colors.white,
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.accent,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
