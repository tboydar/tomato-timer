import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 展開時用計時器已走過的時間接回本輪動作。畫格之間由場景時鐘內插。
class BreakClock extends InheritedWidget {
  const BreakClock({super.key, required this.elapsed, required super.child});

  final Duration elapsed;

  static Duration? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BreakClock>()?.elapsed;

  @override
  bool updateShouldNotify(BreakClock oldWidget) => elapsed != oldWidget.elapsed;
}

enum BreakActivity { walk, calfRaise, restroom, squat }

/// 每分鐘回到同一個坐姿。所有動作都由時間直接求值，掉幀也不會漏掉開關門。
class BreakPose {
  BreakPose(double elapsed)
    : activity =
          BreakActivity.values[(elapsed ~/ 15) % BreakActivity.values.length],
      second = elapsed % 15;

  final BreakActivity activity;
  final double second;

  bool get visiting => activity == BreakActivity.restroom;

  static double _ease(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }

  double _ramp(double start, double end) =>
      _ease((second - start) / (end - start));
  double _pulse(double a, double b, double c, double d) =>
      _ramp(a, b) - _ramp(c, d);

  // 第一段預留階段切換的慶祝時間。每段前後都收回雙腳、回到椅子。
  late final stand = switch (activity) {
    BreakActivity.walk => _pulse(2.3, 3.45, 13.3, 14.55),
    BreakActivity.restroom => _pulse(0.45, 1.65, 13.65, 14.85),
    _ => _pulse(0.65, 1.9, 12.95, 14.2),
  };

  // 起身先前傾，分兩步把腳收回椅子下方，再走到前景。
  late final transfer = 4 * stand * (1 - stand);
  Offset moveFoot(Offset seated, Offset standing, int side) {
    if (stand == 0) return seated;
    if (stand == 1) return standing;
    final shift = _ease((stand - (side == 1 ? 0.3 : 0.0)) / 0.7);
    final lift = 4 * shift * (1 - shift);
    return Offset.lerp(seated, standing, shift)!.translate(0, -7 * lift);
  }

  // 走到門把前稍停，推開後再跨兩步進門。
  late final distance = switch (activity) {
    BreakActivity.walk => 108 * _pulse(3.45, 7.85, 8.45, 12.85),
    BreakActivity.restroom =>
      108 * _ramp(1.65, 4.1) +
          36 * _ramp(4.36, 5.32) -
          144 * _ramp(10.05, 13.35),
    _ => 0.0,
  };
  late final reach = visiting ? _pulse(3.68, 4.08, 4.43, 4.74) : 0.0;
  late final facing = switch (activity) {
    BreakActivity.walk => 1 - 2 * _pulse(7.85, 8.45, 12.85, 13.35),
    BreakActivity.restroom => 1 - 2 * _pulse(6.8, 8.2, 13.35, 13.85),
    _ => 1.0,
  };

  late final door = visiting ? _pulse(0.2, 1.55, 13.45, 14.8) : 0.0;
  late final opening = visiting
      ? _pulse(4.25, 4.95, 5.95, 6.55) + _pulse(8.55, 9.15, 10.1, 10.8)
      : 0.0;
  late final inside = visiting ? _pulse(5.15, 5.95, 9.15, 10.05) : 0.0;

  // 一次步幅 18 個場景單位。支撐腳抵銷身體前進量，另一腳離地往前擺。
  late final _steps = distance / 18;
  late final stride =
      _ease(_steps) * _ease(((visiting ? 144 : 108) - distance) / 18);
  late final bounce = stride * math.pow(math.sin(_steps * math.pi), 2) * 2.1;

  Offset step(int side) {
    final phase = (_steps * facing + (side == 1 ? 1 : 0)) % 2;
    final swing = (phase - 1).clamp(0.0, 1.0);
    final x = 0.5 - phase + 2 * _ease(swing);
    final lift = math.sin(swing * math.pi);
    final depthStep = math.sin(inside * math.pi * 2);
    final crossing = math.max(0.0, side * depthStep);
    return Offset(
      18 * x * facing * stride,
      -7 * lift * lift * stride - 5 * crossing * crossing,
    );
  }

  double _repeat(double period) {
    final phase = ((second - 2) / period).clamp(0.0, 10 / period);
    return (1 - math.cos(phase * math.pi * 2)) / 2;
  }

  late final calf = activity == BreakActivity.calfRaise ? _repeat(2) : 0.0;
  late final squat = activity == BreakActivity.squat ? _repeat(2.5) : 0.0;
  late final praise = activity == BreakActivity.calfRaise
      ? _pulse(4.6, 5, 5.95, 6.45) + _pulse(10.6, 11, 11.95, 12.45)
      : 0.0;

  // 活動區的地面在桌子前方。站立姿勢各關節沿用場景的投影尺度。
  late final ground = Offset(114 + distance, 117);
  late final hip = ground.translate(
    -11 * squat + 3 * calf,
    -40 + 17 * squat - 6 * calf + 2 * stride - bounce,
  );
  late final shoulder = hip.translate(2 * facing + 10 * squat, -21 + 3 * squat);
  late final head = shoulder.translate(2 * facing + 3 * squat, -17);
  late final tilt =
      facing * (0.04 + 0.045 * bounce) + 0.13 * squat - 0.15 * calf;

  // 踮腳時以鞋尖為固定支點，腳跟沿圓弧上提，不讓整隻腳騰空。
  Offset toe(int side) =>
      ground.translate(
        -side * (5.5 - 3 * stride) + 8 * facing,
        -4 + side * 1.35,
      ) +
      step(side);
  Offset heel(int side) => toe(
    side,
  ).translate(-8 * facing * math.cos(calf * 0.92), -8 * math.sin(calf * 0.92));

  // 由髖部、腳跟及兩段等長的腿反推膝蓋位置。深蹲時膝蓋自然向前彎。
  Offset knee(int side) {
    final joint = hip.translate(-side * 3.4, side * 1.35);
    final leg = heel(side) - joint;
    // 髖與腳跟幾乎重合時 distance 會是 0，除以零會讓膝蓋飛出畫面一幀
    if (leg.distance < 1e-6) return joint + leg * 0.5;
    final bend = math.sqrt(
      math.max(0, 18.25 * 18.25 - leg.distanceSquared / 4),
    );
    return joint +
        leg * 0.5 +
        Offset(leg.dy, -leg.dx) * (facing * bend / leg.distance);
  }

  Offset elbow(int side) {
    final swing = -step(side).dx;
    final bend = shoulder.translate(
      -side * 11 + 0.52 * swing - 3 * facing + side * 8 * squat + 16 * squat,
      11 - 8 * squat - 3 * calf,
    );
    return side == -1
        ? Offset.lerp(bend, shoulder.translate(10, 10), reach)!
        : bend;
  }

  Offset hand(int side) {
    final swing = -step(side).dx;
    final wrist = shoulder.translate(
      -side * 11 + swing * 1.15 + 3 * facing + side * 8 * squat + 21 * squat,
      21 - swing.abs() * 0.5 - 22 * squat - 5 * calf,
    );
    return side == -1 ? Offset.lerp(wrist, doorPoint(0.1, 0.5), reach)! : wrist;
  }

  // 鉸鏈在門的右側，門把和伸手的位置以同一組座標投影。
  Offset doorPoint(double u, double v) {
    final angle = opening * 1.48;
    final depth = (1 - u) * math.sin(angle);
    return Offset(
      281 - 46 * (1 - u) * math.cos(angle) / (1 + 0.22 * depth),
      25 + 79 * v + (5 - 13 * v) * depth,
    );
  }
}
