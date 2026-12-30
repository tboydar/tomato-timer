import 'dart:math' as math;

import 'package:flutter/material.dart';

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

class _HourglassState extends State<Hourglass>
    with TickerProviderStateMixin {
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
  bool _flipped = false;
  bool _flowing = false;

  @override
  void initState() {
    super.initState();
    _syncFlow();
  }

  @override
  void didUpdateWidget(Hourglass oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress < 0.995 && widget.progress >= 0.995 && !_flipped) {
      _flipped = true;
      _doFlip();
    }
    _syncFlow();
  }

  void _syncFlow() {
    final shouldFlow = widget.running && widget.progress < 0.995;
    if (shouldFlow && !_flowing) {
      _flowing = true;
      _fall.repeat();
    } else if (!shouldFlow && _flowing) {
      _flowing = false;
      _fall.stop();
    }
  }

  void _doFlip() {
    _flip.forward(from: 0);
  }

  /// 簡單重力沙粒模擬：從頸口落下、堆到底部沙堆上。
  void _step() {
    const dt = 1 / 60;
    if (_grains.length < 40 && _random.nextDouble() < 0.85) {
      _grains.add(_Sand(
        50 + (_random.nextDouble() - 0.5) * 8,
        80,
        (_random.nextDouble() - 0.5) * 10,
        _random.nextDouble() * 20,
      ));
    }
    final pileTop = _pileSurface();
    _grains.removeWhere((g) {
      g.vy += 980 * dt;
      g.x += g.vx * dt;
      g.y += g.vy * dt;
      return g.y >= pileTop;
    });
  }

  double _pileSurface() => 136 - widget.progress.clamp(0.0, 1.0) * 46;

  @override
  void dispose() {
    _fall.dispose();
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = AnimatedBuilder(
      animation: Listenable.merge([_fall, _flip]),
      builder: (context, _) {
        final angle =
            math.pi * Curves.easeInOutBack.transform(_flip.value);
        return Transform.rotate(
          angle: angle,
          child: CustomPaint(
            size: Size(widget.width, widget.width * 1.5),
            painter: _HourglassPainter(
              progress: widget.progress.clamp(0.0, 1.0),
              grains: _grains,
              accent: widget.accent,
              dim: widget.dim,
              sand: widget.sand,
            ),
          ),
        );
      },
    );
    if (widget.onTap == null) {
      return GestureDetector(onTap: _doFlip, child: body);
    }
    return GestureDetector(onTap: widget.onTap, child: body);
  }
}

class _HourglassPainter extends CustomPainter {
  _HourglassPainter({
    required this.progress,
    required this.grains,
    required this.accent,
    required this.dim,
    required this.sand,
  }) : super(repaint: null);

  final double progress;
  final List<_Sand> grains;
  final Color accent;
  final Color dim;
  final Color sand;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);

    final fill = Paint()..style = PaintingStyle.fill;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = dim;

    // 玻璃本體
    final glass = Path()
      ..moveTo(20, 14)
      ..lineTo(80, 14)
      ..lineTo(56, 72)
      ..lineTo(56, 78)
      ..lineTo(80, 136)
      ..lineTo(20, 136)
      ..lineTo(44, 78)
      ..lineTo(44, 72)
      ..close();
    fill.color = const Color(0x08808080);
    canvas.drawPath(glass, fill);
    canvas.drawPath(glass, outline);

    // 上層沙堆（剩餘）
    final topH = (1 - progress) * 50;
    if (topH > 2) {
      final topPile = Path()
        ..moveTo(44, 72)
        ..lineTo(47, 72 - topH)
        ..lineTo(53, 72 - topH)
        ..lineTo(56, 72)
        ..close();
      fill.color = sand;
      canvas.drawPath(topPile, fill);
    }

    // 下層沙堆（已流逝）
    final bottomH = progress * 46;
    if (bottomH > 2) {
      final bottomPile = Path()
        ..moveTo(38, 136)
        ..lineTo(46, 136 - bottomH)
        ..lineTo(54, 136 - bottomH)
        ..lineTo(62, 136)
        ..close();
      fill.color = sand;
      canvas.drawPath(bottomPile, fill);
    }

    // 流動中的沙粒
    fill.color = sand;
    for (final g in grains) {
      canvas.drawRect(Rect.fromCenter(
        center: Offset(g.x, g.y),
        width: 1.8,
        height: 2.8,
      ), fill);
    }

    // 木框
    fill.color = accent.withValues(alpha: 0.9);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(6, 4, 88, 8),
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(6, 138, 88, 8),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      ),
      fill,
    );

    // 玻璃反光
    final shine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x26FFFFFF);
    canvas.drawLine(const Offset(28, 22), const Offset(44, 58), shine);
    canvas.drawLine(const Offset(70, 118), const Offset(60, 90), shine);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_HourglassPainter old) =>
      old.progress != progress ||
      old.accent != accent ||
      old.sand != sand;
}
