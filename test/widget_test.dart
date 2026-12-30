import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomato_timer/main.dart';
import 'package:tomato_timer/models/timer_phase.dart';
import 'package:tomato_timer/services/alert_service.dart';
import 'package:tomato_timer/services/preferences_service.dart';
import 'package:tomato_timer/state/pomodoro_controller.dart';

class _FakeAlerts implements AlertService {
  @override
  Future<void> chime() async {}
}

Future<PomodoroController> _makeController() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = PreferencesService(await SharedPreferences.getInstance());
  return PomodoroController(preferences: prefs, alerts: _FakeAlerts());
}

void main() {
  testWidgets('按下開始後每秒倒數', (tester) async {
    final controller = await _makeController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(TomatoTimerApp(controller: controller));

    expect(find.text('25:00'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow));
    // 橫條有雙擊手勢，單擊要等雙擊逾時（300ms）後才會成立
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(seconds: 1));

    expect(controller.running, isTrue);
    expect(find.text('24:59'), findsOneWidget);
  });

  testWidgets('跳過階段：專注 → 小歇', (tester) async {
    final controller = await _makeController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(TomatoTimerApp(controller: controller));

    await tester.tap(find.byIcon(Icons.skip_next));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(controller.phase, TimerPhase.shortBreak);
    expect(find.text('05:00'), findsOneWidget);
  });
}
