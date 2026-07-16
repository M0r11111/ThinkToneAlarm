import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

enum _Op { add, sub, mul, div }

class _MathProblem {
  const _MathProblem(this.text, this.answer);

  final String text;
  final int answer;
}

_MathProblem _generateProblem() {
  final rnd = Random();
  final op = _Op.values[rnd.nextInt(_Op.values.length)];
  switch (op) {
    case _Op.add:
      final a = rnd.nextInt(50) + 1;
      final b = rnd.nextInt(50) + 1;
      return _MathProblem('$a + $b', a + b);
    case _Op.sub:
      var a = rnd.nextInt(50) + 1;
      var b = rnd.nextInt(50) + 1;
      if (b > a) {
        final t = a;
        a = b;
        b = t;
      }
      return _MathProblem('$a − $b', a - b);
    case _Op.mul:
      final a = rnd.nextInt(11) + 2;
      final b = rnd.nextInt(11) + 2;
      return _MathProblem('$a × $b', a * b);
    case _Op.div:
      final b = rnd.nextInt(11) + 2;
      final quotient = rnd.nextInt(11) + 2;
      final a = b * quotient;
      return _MathProblem('$a ÷ $b', quotient);
  }
}

/// The "think" in Think Tone Alarm: shown when the user tries to actually
/// stop a ringing alarm (sliding "Отмена" on AlarmRingingScreen). Sliding
/// "Отложить" instead skips this entirely - snoozing never requires
/// solving anything. The alarm notification (and its sound/vibration)
/// keeps running the whole time this screen is up; only a correct answer
/// followed by pressing the button reports success back to the caller,
/// which is what actually stops it.
class MathChallengeScreen extends StatefulWidget {
  const MathChallengeScreen({super.key});

  @override
  State<MathChallengeScreen> createState() => _MathChallengeScreenState();
}

class _MathChallengeScreenState extends State<MathChallengeScreen> {
  late _MathProblem _problem = _generateProblem();
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _check() {
    final answer = int.tryParse(_controller.text);
    if (answer == null) {
      setState(() => _error = 'Введите число');
      return;
    }
    if (answer == _problem.answer) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _error = 'Неверно, попробуй ещё';
      _problem = _generateProblem();
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.of(context).pop(false);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF575757),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 24, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 100),
              Image.asset(
                'assets/images/alarm_ring.png',
                width: 180,
                height: 180,
              ),
              const Spacer(flex: 60),
              const Text(
                'Решите пример, чтобы\nвыключить будильник',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _problem.text,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 40,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const Spacer(flex: 60),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Center(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                      ],
                      onChanged: (_) {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmitted: (_) => _check(),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 16,
                        color: Colors.white,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: 'Ответ',
                        hintStyle: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 16,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 18,
                child: _error != null
                    ? Text(
                        _error!,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          color: Color(0xFFFF6B6B),
                        ),
                      )
                    : null,
              ),
              const Spacer(flex: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _check,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Проверить',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 120),
            ],
          ),
        ),
      ),
    );
  }
}
