import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomato_timer/models/timer_phase.dart';
import 'package:tomato_timer/services/alert_service.dart';
import 'package:tomato_timer/services/preferences_service.dart';
import 'package:tomato_timer/state/pomodoro_controller.dart';

class _FakeAlerts implements AlertService {
  int chimes = 0;

  @override
  Future<void> chime() async => chimes++;
}

Future<PomodoroController> _makeController(_FakeAlerts fake) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = PreferencesService(await SharedPreferences.getInstance());
  return PomodoroController(preferences: prefs, alerts: fake);
}

void main() {
  test('倒數到 0 之後自動進入小歇，並記錄一顆蕃茄', () async {
    final fake = _FakeAlerts();
    final controller = await _makeController(fake);
    await controller.updateConfig(
      controller.config.copyWith(
        focusMinutes: 1,
        autoStartNext: false,
        soundEnabled: true,
      ),
    );

    controller.start();
    for (var i = 0; i < 60; i++) {
      controller.tick();
    }

    expect(controller.phase, TimerPhase.shortBreak);
    expect(controller.completedFocusCount, 1);
    expect(controller.running, isFalse, reason: 'autoStartNext 關閉時應暫停');
    expect(fake.chimes, 1);
    expect(controller.celebrating, isTrue, reason: '時間到應該進入閃爍慶祝');
  });

  test('完成第 4 顆蕃茄後進入長休', () async {
    final fake = _FakeAlerts();
    final controller = await _makeController(fake);
    await controller.updateConfig(
      controller.config.copyWith(
        focusMinutes: 1,
        autoStartNext: true,
        soundEnabled: true,
      ),
    );

    for (var round = 1; round <= 4; round++) {
      controller.start();
      for (var i = 0; i < 60; i++) {
        controller.tick();
      }
      if (round < 4) {
        expect(controller.phase, TimerPhase.shortBreak,
            reason: '第 $round 輪後應進入小歇');
        controller.skipPhase();
        expect(controller.phase, TimerPhase.focus);
      } else {
        expect(controller.phase, TimerPhase.longBreak,
            reason: '第 4 輪後應進入長休');
      }
    }

    expect(controller.completedFocusCount, 4);
    expect(fake.chimes, 4);
  });

  test('跳過階段不計蕃茄也不播音效', () async {
    final fake = _FakeAlerts();
    final controller = await _makeController(fake);

    controller.skipPhase();

    expect(controller.phase, TimerPhase.shortBreak);
    expect(controller.completedFocusCount, 0);
    expect(fake.chimes, 0);
  });

  test('重設會把目前階段回滿並停止計時', () async {
    final controller = await _makeController(_FakeAlerts());

    controller.start();
    controller.tick();
    controller.tick();
    expect(controller.remainingLabel, '24:58');

    controller.resetPhase();

    expect(controller.remainingLabel, '25:00');
    expect(controller.running, isFalse);
  });

  test('今日蕃茄數：同一天保留，跨天重置', () async {
    SharedPreferences.setMockInitialValues({
      'completedFocusCount': 3,
      'completedCountDate': PomodoroController.todayKey(DateTime(2020, 1, 1)),
    });
    final oldPrefs =
        PreferencesService(await SharedPreferences.getInstance());
    final oldController =
        PomodoroController(preferences: oldPrefs, alerts: _FakeAlerts());
    expect(oldController.completedFocusCount, 0, reason: '跨天應重置');

    SharedPreferences.setMockInitialValues({
      'completedFocusCount': 3,
      'completedCountDate': PomodoroController.todayKey(),
    });
    final todayPrefs =
        PreferencesService(await SharedPreferences.getInstance());
    final todayController =
        PomodoroController(preferences: todayPrefs, alerts: _FakeAlerts());
    expect(todayController.completedFocusCount, 3, reason: '同一天應保留');
  });
}
