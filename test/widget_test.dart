import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tomato_timer/main.dart';
import 'package:tomato_timer/models/timer_phase.dart';
import 'package:tomato_timer/services/alert_service.dart';
import 'package:tomato_timer/services/preferences_service.dart';
import 'package:tomato_timer/state/pomodoro_controller.dart';
import 'package:tomato_timer/ui/hourglass.dart';
import 'package:tomato_timer/ui/timer_bar.dart';
import 'package:tomato_timer/ui/work_scene.dart';

class _FakeAlerts implements AlertService {
  @override
  Future<void> chime() async {}

  @override
  Future<void> dispose() async {}
}

Future<PomodoroController> _makeController() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = PreferencesService(await SharedPreferences.getInstance());
  return PomodoroController(preferences: prefs, alerts: _FakeAlerts());
}

Future<Uint8List> _pixels(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final data = await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      return await image.toByteData();
    } finally {
      image.dispose();
    }
  });
  return data!.buffer.asUint8List();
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

  testWidgets('420 × 60 小圖展開，420 × 180 右上角可收合', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 60);
    addTearDown(tester.view.reset);
    final controller = await _makeController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(TomatoTimerApp(controller: controller));
    expect(tester.getSize(find.byType(TimerBar)), const Size(420, 60));
    await tester.tap(find.byType(WorkScene).first);
    await tester.pump(const Duration(milliseconds: 350));
    tester.view.physicalSize = const Size(420, 180);
    await tester.pump();
    expect(tester.getSize(find.byType(TimerBar)), const Size(420, 180));
    expect(find.byType(WorkScene), findsOneWidget);
    await tester.tap(find.byTooltip('收合'));
    await tester.pump(const Duration(milliseconds: 350));
    tester.view.physicalSize = const Size(420, 60);
    await tester.pump();
    expect(find.byType(WorkScene), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('展開時紅綠燈區域只保留半透明背景，完工亮燈後切換沙漏', (tester) async {
    final controller = await _makeController();
    addTearDown(controller.dispose);
    expect(controller.config.soundEnabled, isFalse);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 420,
              height: 180,
              child: TimerBar(controller: controller, expanded: true),
            ),
          ),
        ),
      ),
    );
    Future<int> backgroundAlpha() async {
      final rgba = await _pixels(tester, key);
      expect(rgba.length, 420 * 180 * 4);
      final pixels = rgba.buffer.asUint32List();
      for (var y = 0; y < 30; y++) {
        final row = pixels.getRange(y * 420, y * 420 + 86);
        expect(row.every((pixel) => pixel == pixels.first), isTrue);
      }
      return rgba[3];
    }

    // Flutter 層完全透明（玻璃由原生 NSVisualEffectView 負責）
    await controller.updateConfig(
      controller.config.copyWith(backgroundOpacity: 0.40),
    );
    final alpha = await backgroundAlpha();
    expect(alpha, 0, reason: '非慶祝狀態下 Flutter 層應完全透明');
    controller.remaining = const Duration(seconds: 1);
    controller.start();
    controller.tick();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(await backgroundAlpha(), inExclusiveRange(alpha, 255));
    final scene = tester.widget<WorkScene>(find.byType(WorkScene));
    expect(scene.celebrating, isTrue);
    expect(scene.progress, 1.0);
    expect(scene.isFocus, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(Hourglass), findsOneWidget);
    expect(await backgroundAlpha(), alpha);
  });

  testWidgets('場景與沙粒在同一秒內持續重繪，暫停時維持靜止', (tester) async {
    final key = GlobalKey();
    for (final isScene in [true, false]) {
      Future<void> show(bool running) async {
        await tester.pumpWidget(
          Center(
            child: RepaintBoundary(
              key: key,
              child: isScene
                  ? WorkScene(
                      progress: 0.4,
                      running: running,
                      isFocus: true,
                      celebrating: false,
                      accent: Colors.red,
                      ink: Colors.black,
                      dim: Colors.black26,
                    )
                  : Hourglass(progress: 0.4, running: running, width: 70),
            ),
          ),
        );
        await tester.pump();
      }

      await show(true);
      final start = await _pixels(tester, key);
      await tester.pump(const Duration(milliseconds: 160));
      expect(listEquals(start, await _pixels(tester, key)), isFalse);
      await show(false);
      final paused = await _pixels(tester, key);
      await tester.pump(const Duration(milliseconds: 160));
      expect(listEquals(paused, await _pixels(tester, key)), isTrue);
    }
  });

  testWidgets('休息中途展開接續動作，暫停後保留姿勢，減少動態效果時回座', (tester) async {
    final controller = await _makeController();
    addTearDown(controller.dispose);
    controller.skipPhase();
    controller.remaining =
        controller.totalForPhase - const Duration(seconds: 20);
    final key = GlobalKey();
    Future<void> show({bool reduceMotion = false}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 420,
                  height: 180,
                  child: TimerBar(controller: controller, expanded: true),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    // 第 20 秒提示框所在的場景座標，沒有提示時應該只有視窗的半透明底色。
    Future<int> tipAlpha() async {
      final rect = tester.getRect(find.byType(WorkScene));
      final x = (rect.left + rect.width * 181 / 300).round();
      final y = (rect.top + rect.height * 21 / 130).round();
      return (await _pixels(tester, key))[4 * (420 * y + x) + 3];
    }

    await show();
    expect(await tipAlpha(), 255);
    final paused = await _pixels(tester, key);
    await tester.pump(const Duration(seconds: 4));
    expect(listEquals(paused, await _pixels(tester, key)), isTrue);
    controller.start();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(await tipAlpha(), lessThan(255));
    await show(reduceMotion: true);
    final still = await _pixels(tester, key);
    await tester.pump(const Duration(milliseconds: 400));
    expect(listEquals(still, await _pixels(tester, key)), isTrue);
  });
}
