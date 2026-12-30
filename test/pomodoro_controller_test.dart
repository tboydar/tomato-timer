import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomato_timer/models/pomodoro_config.dart';
import 'package:tomato_timer/models/timer_phase.dart';
import 'package:tomato_timer/services/alert_service.dart';
import 'package:tomato_timer/services/preferences_service.dart';
import 'package:tomato_timer/state/pomodoro_controller.dart';

class _FakeAlerts implements AlertService {
  int chimes = 0;

  @override
  Future<void> chime() async => chimes++;

  @override
  Future<void> dispose() async {}
}

Future<PomodoroController> _makeController(_FakeAlerts fake) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = PreferencesService(await SharedPreferences.getInstance());
  final controller = PomodoroController(preferences: prefs, alerts: fake);
  addTearDown(controller.dispose);
  return controller;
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
            reason:
                '第 4 輪後應進入長休（count=${controller.completedFocusCount}）');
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
    addTearDown(oldController.dispose);
    expect(oldController.completedFocusCount, 0, reason: '跨天應重置');

    SharedPreferences.setMockInitialValues({
      'completedFocusCount': 3,
      'completedCountDate': PomodoroController.todayKey(),
    });
    final todayPrefs =
        PreferencesService(await SharedPreferences.getInstance());
    final todayController =
        PomodoroController(preferences: todayPrefs, alerts: _FakeAlerts());
    addTearDown(todayController.dispose);
    expect(todayController.completedFocusCount, 3, reason: '同一天應保留');
  });

  test('髒資料設定會被 normalized 夾回安全範圍', () async {
    final fake = _FakeAlerts();
    final controller = await _makeController(fake);
    // roundsBeforeLongBreak = 0 在舊版會讓 _nextPhase 取餘數除以零
    await controller.updateConfig(const PomodoroConfig(
      focusMinutes: -5,
      shortBreakMinutes: 0,
      longBreakMinutes: 999,
      roundsBeforeLongBreak: 0,
      backgroundOpacity: 99,
    ));

    expect(controller.config.focusMinutes, 1);
    expect(controller.config.shortBreakMinutes, 1);
    expect(controller.config.longBreakMinutes, 180);
    expect(controller.config.roundsBeforeLongBreak, 1);
    expect(controller.config.backgroundOpacity, 1.0);

    controller.start();
    controller.tick();
    // 不應拋例外，且時長為正數、進度在 0..1 之間
    expect(controller.progress, inInclusiveRange(0.0, 1.0));
  });

  test('暫停時 tick 不改變狀態', () async {
    final controller = await _makeController(_FakeAlerts());
    controller.start();
    controller.tick();
    final label = controller.remainingLabel;
    controller.pause();
    controller.tick();
    controller.tick();
    expect(controller.remainingLabel, label);
    expect(controller.phase, TimerPhase.focus);
  });

  test('慶祝中手動跳過會立即清除慶祝狀態', () async {
    final fake = _FakeAlerts();
    final controller = await _makeController(fake);
    await controller.updateConfig(controller.config.copyWith(
      focusMinutes: 1,
      autoStartNext: false,
      soundEnabled: true,
    ));
    controller.start();
    for (var i = 0; i < 60; i++) {
      controller.tick();
    }
    expect(controller.celebrating, isTrue);
    expect(controller.celebratedPhase, TimerPhase.focus);

    controller.skipPhase();
    expect(controller.celebrating, isFalse);
    expect(controller.celebratedPhase, isNull);
    expect(fake.chimes, 1, reason: '跳過不播音效');
  });
}
