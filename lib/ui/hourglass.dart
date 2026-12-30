import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 物理沙漏 ⏳
///
/// 休息計時的視覺化：沙粒從上方沙堆流下、用簡單重力堆在底部；
/// 沙漏滴完時會可愛地翻轉一圈（轉 180° 帶一點回彈）。
class Hourglass extends StatefulWidget {
  const Hourglass({
    super.key,
    required this.progress,
    required this.running,
    this.width = 26,
    this.accent = const Color(0xFF2E7D32),
    this.dim = const Color(0x33800000),
    this.sand = const Color(0xFFFFC107),
    this.onTap,
  });

  /// 0.0 → 剛翻面（上層滿）；1.0 → 滴完（下層滿）。
  final double progress;

  /// 計時中才會有沙粒流動。
  final bool running;

  final double width;
  final Color accent;
  final Color dim;
  final Color sand;

  /// 沒給就用「翻轉」當點擊反應。
  final VoidCallback? onTap;

  @override
  State<Hourglass> createState() => _HourglassState();
}

class _Sand {
  _Sand(this.x, this.y, this.vx, this.vy);
  double x, y, vx, vy;
}

double _pileTop(double progress) =>
    136 - 46 * progress - 8 * math.sqrt(progress);

class _HourglassState extends State<Hourglass> with TickerProviderStateMixin {
  late final AnimationController _fall = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_step);

  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  final List<_Sand> _grains = [];
  final math.Random _random = math.Random();
  Duration _last = Duration.zero;
  double _pendingGrains = 0;
  bool _animate = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = !MediaQuery.disableAnimationsOf(context);
    _syncFlow();
  }

  @override
  void didUpdateWidget(Hourglass oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress < oldWidget.progress) {
      _grains.clear();
      _pendingGrains = 0;
      _flip.reset();
    }
    if (oldWidget.progress < 0.999 && widget.progress >= 0.999) {
      _grains.clear();
      _doFlip();
    }
    _syncFlow();
  }

  void _syncFlow() {
    final flowing = _animate && widget.running && widget.progress < 0.999;
    if (flowing && !_fall.isAnimating) {
      _last = Duration.zero;
      _fall.repeat();
    } else if (!flowing) {
      _fall.stop();
    }
  }

  void _doFlip() {
    if (_animate) _flip.forward(from: 0);
  }

  /// 以實際經過時間計算落沙量與重力，避免更新率改變下落速度。
  void _step() {
    final now = _fall.lastElapsedDuration ?? Duration.zero;
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    _pendingGrains += dt * 42;
    while (_pendingGrains >= 1) {
      _pendingGrains--;
      _grains.add(
        _Sand(
          48 + _random.nextDouble() * 4,
          76,
          (_random.nextDouble() - 0.5) * 14,
          _random.nextDouble() * 30,
        ),
      );
    }
    final top = _pileTop(widget.progress.clamp(0.0, 1.0));
    _grains.removeWhere((g) {
      g.vy += 980 * dt;
      g.x += g.vx * dt;
      g.y += g.vy * dt;
      return g.y >= top + (g.x - 50).abs() * 0.5;
    });
  }

  @override
  void dispose() {
    _fall.dispose();
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 手動翻轉會讓落沙方向與視覺短暫不一致，預設不響應點擊；
    // 翻轉由「滴完」事件（progress 達標）自動觸發。
    final glass = RepaintBoundary(
      child: RotationTransition(
        turns: _flip,
        child: RotationTransition(
          turns: _flip
              .drive(CurveTween(curve: Curves.easeInOutBack))
              .drive(Tween(begin: 0.0, end: 0.5)),
          child: CustomPaint(
            size: Size(widget.width, widget.width * 1.5),
            painter: _HourglassPainter(
              progress: widget.progress.clamp(0.0, 1.0),
              grains: _grains,
              accent: widget.accent,
              dim: widget.dim,
              sand: widget.sand,
              repaint: _fall,
            ),
          ),
        ),
      ),
    );
    if (widget.onTap == null) return glass;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: glass,
    );
  }
}

class _HourglassPainter extends CustomPainter {
  _HourglassPainter({
    required this.progress,
    required this.grains,
    required this.accent,
    required this.dim,
    required this.sand,
    required super.repaint,
  });

  final double progress;
  final List<_Sand> grains;
  final Color accent;
  final Color dim;
  final Color sand;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    final glass = Path()
      ..moveTo(17, 14)
      ..cubicTo(17, 53, 45, 58, 45, 75)
      ..cubicTo(45, 92, 17, 97, 17, 136)
      ..lineTo(83, 136)
      ..cubicTo(83, 97, 55, 92, 55, 75)
      ..cubicTo(55, 58, 83, 53, 83, 14)
      ..close();
    const bounds = Rect.fromLTRB(17, 14, 83, 136);
    final edge = Color.lerp(const Color(0xFF487C91), dim, 0.32)!;
    final pane = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0x8C7ACFD2),
          Color(0x9DFFFFFF),
          Color(0x80C3EAE8),
          Color(0x9164AFB9),
        ],
      ).createShader(bounds);
    canvas.drawPath(glass, pane);

    canvas.save();
    canvas.clipPath(glass);
    final amber = Color.lerp(sand, const Color(0xFFE25318), 0.65)!;
    final grainsPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          amber,
          sand,
          Color.lerp(sand, const Color(0xFFFFFFFF), 0.36)!,
          amber,
        ],
      ).createShader(bounds);
    // 沙面隨容器寬度變化。下方沙堆的尖端也是落沙的碰撞位置。
    if (progress < 1) {
      final y = 75 - 54 * math.sqrt(1 - progress);
      final top = Path()
        ..moveTo(12, y)
        ..quadraticBezierTo(50, y + 4, 88, y)
        ..lineTo(88, 76)
        ..lineTo(12, 76)
        ..close();
      canvas.drawPath(top, grainsPaint);
    }
    if (progress > 0) {
      final tip = _pileTop(progress);
      final bottom = Path()
        ..moveTo(12, tip + 19)
        ..lineTo(50, tip)
        ..lineTo(88, tip + 19)
        ..lineTo(88, 137)
        ..lineTo(12, 137)
        ..close();
      canvas.drawPath(bottom, grainsPaint);
    }
    final grain = Paint()..color = amber;
    for (final g in grains) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(g.x, g.y), width: 3, height: 4.4),
        grain,
      );
    }
    canvas.restore();

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.7
      ..color = edge;
    canvas.drawPath(glass, outline);
    final highlight = Path()
      ..moveTo(26, 24)
      ..quadraticBezierTo(28, 37, 35, 45)
      ..moveTo(65, 105)
      ..quadraticBezierTo(73, 115, 74, 126);
    canvas.drawPath(
      highlight,
      outline
        ..color = const Color(0xDDFFFFFF)
        ..strokeWidth = 4.2,
    );

    for (final y in [3.0, 135.0]) {
      final rim = Rect.fromLTWH(7, y, 86, 12);
      final frame = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(accent, const Color(0xFFFFFFFF), 0.4)!,
            accent,
            Color.lerp(accent, const Color(0xFF193855), 0.52)!,
          ],
        ).createShader(rim);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rim, const Radius.circular(5)),
        frame,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HourglassPainter old) =>
      old.progress != progress ||
      old.accent != accent ||
      old.dim != dim ||
      old.sand != sand;
}
