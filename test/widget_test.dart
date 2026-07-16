import 'package:flutter_test/flutter_test.dart';

import 'package:thinktonealarm/main.dart';

void main() {
  testWidgets('Onboarding screen shows title and CTA button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ThinkToneAlarmApp(onboardingSeen: false));

    expect(find.text('МЫСЛЕННЫЙ СИГНАЛ ТРЕВОГИ'), findsOneWidget);
    expect(find.text('Начать'), findsOneWidget);
  });
}
