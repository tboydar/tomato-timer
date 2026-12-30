import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 3D 工作場景 🏗️（自製迷你 3D 引擎：旋轉相機 + 透視投影 + 面排序）
///
/// 中央是戴安全帽的火柴工人在書桌前工作：
/// - 專注：打字動畫，左邊的台北 101 隨進度一節一節長高
/// - 休息：靠椅背伸展放鬆
/// - 慶祝：舉雙手跳 🎉
class WorkScene extends StatefulWidget {
  const WorkScene({
    super.key,
    required this.progress,
    required this.running,
    required this.isFocus,
    required this.celebrating,
    required this.accent,
    required this.ink,
    required this.dim,
    this.width = 300,
    this.height = 130,
  });

  final double progress;
  final bool running;
  final bool isFocus;
  final bool celebrating;
  final Color accent;
  final Color ink;
  final Color dim;
  final double width;
  final double height;

  @override
  State<WorkScene> createState() => _WorkSceneState();
}

class _WorkSceneState extends State<WorkScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(days: 365),
  )..addListener(_update)..repeat();

  double _blend = 0; // 0 = 工作姿勢, 1 = 放鬆姿勢
  double _cheer = 0; // 0..1 舉手慶祝
  Duration _last = Duration.zero;

  void _update() {
    final now = _clock.lastElapsedDuration ?? _last;
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    final step = dt.clamp(0.0, 0.1);
    final targetBlend = widget.isFocus ? 0.0 : 1.0;
    final targetCheer = widget.celebrating ? 1.0 : 0.0;
    _blend += (targetBlend - _blend) * (step * 6).clamp(0.0, 1.0);
    _cheer += (targetCheer - _cheer) * (step * 10).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(widget.width, widget.height),
      painter: _ScenePainter(
        time: _last.inMicroseconds / 1e6,
        blend: _blend,
        cheer: _cheer,
        progress: widget.progress.clamp(0.0, 1.0),
        isFocus: widget.isFocus,
        celebrating: widget.celebrating,
        accent: widget.accent,
        ink: widget.ink,
        dim: widget.dim,
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.time,
    required this.blend,
    required this.cheer,
    required this.progress,
    required this.isFocus,
    required this.celebrating,
    required this.accent,
    required this.ink,
    required this.dim,
  });

  final double time;
  final double blend;
  final double cheer;
  final double progress;
  final bool isFocus;
  final bool celebrating;
  final Color accent;
  final Color ink;
  final Color dim;

  // 相機參數
  static const _yaw = -0.46;
  static const _pitch = 0.22;
  static const _fl = 430.0;
  static const _dist = 520.0;

  Offset _p(Size s, double x, double y, double z) {
    final cy = math.cos(_yaw), sy = math.sin(_yaw);
    final cp = math.cos(_pitch), sp = math.sin(_pitch);
    final x1 = x * cy + z * sy;
    final z1 = -x * sy + z * cy;
    final y2 = y * cp - z1 * sp;
    final z2 = y * sp + z1 * cp;
    final k = _fl / (z2 + _dist);
    return Offset(s.width / 2 + x1 * k, s.height * 0.64 - y2 * k);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 世界座標以 300x130 為基準，等比縮放。
    final gs = size.height / 130;
    canvas.save();
    canvas.translate(size.width / 2, 0);
    canvas.scale(gs);
    canvas.translate(-150, 0);
    final s = const Size(300, 130);

    _drawGrid(canvas, s);
    if (isFocus) _drawTower(canvas, s);
    _drawShadow(canvas, s);
    _drawDeskSetup(canvas, s);
    _drawPlant(canvas, s);
    _drawWorker(canvas, s);
    if (celebrating) _drawSparkles(canvas, s);
    canvas.restore();
  }

  // ---------- 場景元素 ----------

  void _drawGrid(Canvas canvas, Size s) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = dim.withValues(alpha: 0.35);
    const range = 100.0, step = 20.0, near = 42.0, far = -110.0;
    for (var gx = -range; gx <= range; gx += step) {
      canvas.drawLine(_p(s, gx, 0, far), _p(s, gx, 0, near), paint);
    }
    for (var gz = far; gz <= near; gz += step) {
      canvas.drawLine(_p(s, -range, 0, gz), _p(s, range, 0, gz), paint);
    }
  }

  void _drawBox(
    Canvas canvas,
    Size s, {
    required double x,
    required double y,
    required double z,
    required double w,
    required double h,
    required double d,
    required Color color,
    bool filled = true,
    Paint? outline,
  }) {
    final hx = w / 2, hy = h / 2, hd = d / 2;
    final corners = <List<double>>[
      [x - hx, y - hy, z - hd], [x + hx, y - hy, z - hd],
      [x + hx, y + hy, z - hd], [x - hx, y + hy, z - hd],
      [x - hx, y - hy, z + hd], [x + hx, y - hy, z + hd],
      [x + hx, y + hy, z + hd], [x - hx, y + hy, z + hd],
    ];
    // 面：前、右、左、上、後（底面不畫），各給明暗
    const faces = [
      [4, 5, 6, 7],
      [1, 2, 6, 5],
      [0, 3, 7, 4],
      [0, 1, 5, 4],
      [0, 1, 2, 3],
    ];
    const shades = [1.0, 0.74, 0.74, 1.12, 0.6];
    for (var i = 0; i < faces.length; i++) {
      final pts =
          faces[i].map((c) => _p(s, corners[c][0], corners[c][1], corners[c][2])).toList();
      final path = Path()..addPolygon(pts, true);
      if (!filled) {
        canvas.drawPath(path, outline ?? (Paint()..color = dim));
        continue;
      }
      final shade = shades[i];
      final c = shade >= 1
          ? Color.lerp(color, Colors.white, shade - 1)!
          : Color.lerp(color, Colors.black, 1 - shade)!;
      canvas.drawPath(path, Paint()..color = c);
    }
  }

  void _drawTower(Canvas canvas, Size s) {
    final floors = progress * 101;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = dim;
    const bx = -70.0, bz = -55.0;

    // 以基座地面點為中心縮小整座塔，避免超出畫面
    final base = _p(s, bx, 0, bz);
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.scale(0.6);
    canvas.translate(-base.dx, -base.dy);

    var tierBottom = 0.0;
    final podiumH = 14.0;

    // 基座（5 樓）：填滿部分 + 藍圖線框
    final podiumDone = (floors / 5).clamp(0.0, 1.0);
    if (podiumDone > 0.03) {
      _drawBox(canvas, s,
          x: bx,
          y: podiumH * podiumDone / 2,
          z: bz,
          w: 26, h: podiumH * podiumDone, d: 26,
          color: accent, outline: outline);
    }
    if (podiumDone < 0.97) {
      _drawBox(canvas, s,
          x: bx,
          y: podiumH * podiumDone + podiumH * (1 - podiumDone) / 2,
          z: bz,
          w: 26, h: podiumH * (1 - podiumDone), d: 26,
          color: accent, filled: false, outline: outline);
    }
    tierBottom = podiumH;

    // 塔身 8 節（每節 12 樓）
    for (var tier = 0; tier < 8; tier++) {
      final done =
          (floors - 5 - tier * 12).clamp(0.0, 12.0) / 12.0;
      final w = 24.0 - tier * 2.2;
      final h = 10.5;
      if (h * done > 0.5) {
        _drawBox(canvas, s,
            x: bx,
            y: tierBottom + h * done / 2,
            z: bz,
            w: w, h: h * done, d: w,
            color: accent, outline: outline);
      }
      // 未完工部分畫藍圖線框
      if (done < 0.98) {
        _drawBox(canvas, s,
            x: bx,
            y: tierBottom + h * done + (h * (1 - done)) / 2,
            z: bz,
            w: w, h: h * (1 - done), d: w,
            color: accent, filled: false, outline: outline);
      }
      tierBottom += h;
    }

    // 尖塔：完工亮起
    if (progress >= 0.999) {
      final spirePaint = Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFC107);
      canvas.drawLine(
          _p(s, bx, tierBottom, bz), _p(s, bx, tierBottom + 12, bz),
          spirePaint);
    }

    canvas.restore();
  }

  void _drawShadow(Canvas canvas, Size s) {
    final paint = Paint()..color = const Color(0x14000000);
    canvas.drawCircle(_p(s, 0, 0.1, 4), 30, paint);
    canvas.drawCircle(_p(s, -66, 0.1, -55), 22, Paint()
      ..color = const Color(0x0d000000));
  }

  void _drawDeskSetup(Canvas canvas, Size s) {
    final wood = Color.lerp(accent, Colors.brown, 0.45)!;
    // 桌腳
    for (final dx in const [-28.0, 28.0]) {
      for (final dz in const [-8.0, 16.0]) {
        _drawBox(canvas, s, x: dx, y: 12.5, z: dz, w: 2.6, h: 25, d: 2.6,
            color: wood);
      }
    }
    // 桌面
    _drawBox(canvas, s, x: 0, y: 26.5, z: 4, w: 64, h: 3, d: 30,
        color: wood);
    // 螢幕（微傾斜的矩形）
    final screenDark = Color.lerp(ink, Colors.black, 0.35)!;
    final quad = Path()
      ..addPolygon([
        _p(s, 1, 28.5, -1), _p(s, 17, 28.5, -1),
        _p(s, 17, 38.5, -7), _p(s, 1, 38.5, -7),
      ], true);
    canvas.drawPath(quad, Paint()..color = screenDark);
    final glow = Path()
      ..addPolygon([
        _p(s, 2.4, 29.6, -1.6), _p(s, 15.6, 29.6, -1.6),
        _p(s, 15.6, 37, -6.2), _p(s, 2.4, 37, -6.2),
      ], true);
    canvas.drawPath(glow, Paint()
      ..color = Color.lerp(accent, Colors.white, 0.55)!
          .withValues(alpha: 0.9));
    // 鍵盤
    _drawBox(canvas, s, x: 3, y: 28.6, z: 9, w: 13, h: 0.8, d: 5,
        color: screenDark);
    // 椅子
    final chair = Color.lerp(ink, Colors.black, 0.15)!;
    _drawBox(canvas, s, x: 0, y: 32, z: -16, w: 15, h: 2.6, d: 15,
        color: chair);
    for (final dx in const [-5.5, 5.5]) {
      for (final dz in const [-5.5, 5.5]) {
        canvas.drawLine(_p(s, dx, 31, dz), _p(s, dx * 1.5, 0, dz * 1.6),
            Paint()
              ..strokeWidth = 2
              ..color = chair);
      }
    }
    _drawBox(canvas, s, x: 0, y: 47, z: -22.5, w: 3, h: 28, d: 2.5,
        color: chair); // 椅背
  }

  void _drawWorker(Canvas canvas, Size s) {
    final t = time;
    final workW = 1 - blend; // 工作姿勢權重
    final bodyBob = math.sin(t * 9) * 1.0 * workW +
        math.sin(t * 2.4) * 1.2 * blend;
    final hop = math.sin(t * 7).abs() * 3.2 * cheer;

    Offset j(double wx, double wy, double wz, double rx, double ry,
        double rz) {
      final bx2 = wx + (rx - wx) * blend;
      final by2 = wy + (ry - wy) * blend + bodyBob + hop;
      final bz2 = wz + (rz - wz) * blend;
      return _p(s, bx2, by2, bz2);
    }

    // 關節（工作姿勢 / 放鬆姿勢）
    final typingL = math.sin(t * 9) * 1.8 * workW;
    final typingR = math.sin(t * 9 + 2.1) * 1.8 * workW;
    final hip = j(0, 36, -16, 0, 36, -16);
    final neck = j(0, 58, -17, 0, 56, -24);
    final headC = j(0, 66, -17, 0, 64, -24);
    final elbowL = j(-11, 47, -8, -11, 52, -20);
    final elbowR = j(11, 47, -8, 11, 52, -20);
    final handL = j(-4, 30.5 + typingL, 0, -4, 68, -26);
    final handR = j(4, 30.5 + typingR, 0, 4, 68, -26);
    final kneeL = j(-9, 18, -10, -11, 17, -2);
    final kneeR = j(9, 18, -10, 11, 17, -2);
    final footL = j(-9, 1, -2, -11, 1, 10);
    final footR = j(9, 1, -2, 11, 1, 10);

    // 慶祝：舉手
    Offset cheerMix(Offset normal, Offset cheered) {
      return Offset.lerp(normal, cheered, cheer)!;
    }

    final shoulderL = Offset.lerp(
        _p(s, -7, 57, -17), _p(s, -8, 58, -17), blend)!;
    final shoulderR = Offset.lerp(
        _p(s, 7, 57, -17), _p(s, 8, 58, -17), blend)!;
    final handLC = cheerMix(handL, _p(s, -13, 76 + hop, -14));
    final handRC = cheerMix(handR, _p(s, 13, 76 + hop, -14));
    final elbowLC = cheerMix(elbowL, _p(s, -16, 64, -14));
    final elbowRC = cheerMix(elbowR, _p(s, 16, 64, -14));

    final limb = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.4
      ..color = ink;
    final torso = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5.4
      ..color = ink;

    // 腿
    canvas.drawLine(hip, kneeL, limb);
    canvas.drawLine(kneeL, footL, limb);
    canvas.drawLine(hip, kneeR, limb);
    canvas.drawLine(kneeR, footR, limb);
    // 身體
    canvas.drawLine(hip, neck, torso);
    // 手臂
    canvas.drawLine(shoulderL, elbowLC, limb);
    canvas.drawLine(elbowLC, handLC, limb);
    canvas.drawLine(shoulderR, elbowRC, limb);
    canvas.drawLine(elbowRC, handRC, limb);
    // 頭 + 安全帽
    final headR = 5.6;
    canvas.drawCircle(headC, headR, Paint()..color = ink);
    final hat = Paint()..color = accent;
    canvas.drawArc(
      Rect.fromCircle(center: headC, radius: headR + 1.2),
      math.pi, math.pi, true, hat,
    );
    canvas.drawLine(
      Offset(headC.dx - headR - 2.6, headC.dy - 1.4),
      Offset(headC.dx + headR + 2.6, headC.dy - 1.4),
      Paint()
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = accent,
    );
    // 打字中的鍵盤震動小星星
    if (workW > 0.6 && !celebrating) {
      final spark = (math.sin(t * 9) > 0.92);
      if (spark) {
        canvas.drawCircle(
            Offset(handR.dx + 3, handR.dy - 3), 1.1,
            Paint()..color = accent);
      }
    }
  }

  void _drawPlant(Canvas canvas, Size s) {
    // 右前方小盆栽，讓畫面平衡
    _drawBox(canvas, s, x: 52, y: 4, z: 20, w: 9, h: 8, d: 9,
        color: Color.lerp(accent, Colors.orange, 0.5)!);
    final leaf = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF66BB6A);
    final sway = math.sin(time * 1.8) * 1.2;
    canvas.drawLine(_p(s, 52, 8, 20), _p(s, 52 + sway, 20, 20), leaf);
    canvas.drawLine(_p(s, 52, 10, 20), _p(s, 48 + sway, 17, 20), leaf);
    canvas.drawLine(_p(s, 52, 10, 20), _p(s, 56 + sway, 16, 20), leaf);
  }

  void _drawSparkles(Canvas canvas, Size s) {
    final paint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFC107);
    final t = time;
    for (final spec in const [
      [-30.0, 78.0, 1.0], [-92.0, 62.0, 1.7], [24.0, 66.0, 0.7],
    ]) {
      final tw = (math.sin(t * 6 + spec[2] * 5) + 1) / 2;
      final c = _p(s, spec[0], spec[1], -20);
      final r = 3.2 * tw * spec[2];
      canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), paint);
      canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), paint);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}
