import 'package:flutter/material.dart';

/// 台北 101 施工視覺化 🏗️
///
/// 專注計時的進度圖：藍圖 → 一樓一樓蓋起來 → 101 樓完工亮燈。
/// [progress] 0.0 = 動工前，1.0 = 101 樓完工；[celebrating] 時全棟亮燈加 ✨。
class Taipei101 extends StatelessWidget {
  const Taipei101({
    super.key,
    required this.progress,
    this.celebrating = false,
    this.width = 26,
    this.accent = const Color(0xFFE53935),
    this.dim = const Color(0x33800000),
    this.lit = const Color(0xFFFFC107),
    this.onTap,
  });

  final double progress;
  final bool celebrating;
  final double width;
  final Color accent;
  final Color dim;
  final Color lit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = CustomPaint(
      size: Size(width, width * 1.6),
      painter: _Taipei101Painter(
        progress: progress.clamp(0.0, 1.0),
        celebrating: celebrating,
        accent: accent,
        dim: dim,
        lit: lit,
      ),
    );
    if (onTap == null) return body;
    return GestureDetector(onTap: onTap, child: body);
  }
}

class _Taipei101Painter extends CustomPainter {
  _Taipei101Painter({
    required this.progress,
    required this.celebrating,
    required this.accent,
    required this.dim,
    required this.lit,
  });

  final double progress;
  final bool celebrating;
  final Color accent;
  final Color dim;
  final Color lit;

  // 畫布座標 100 x 160：地上基座 + 8 層塔身 + 尖塔。
  static const _baseY = 148.0;
  static const _podiumH = 16.0;
  static const _tierH = 12.0;
  static const _tierGap = 2.0;
  static const _tiers = 8;
  static const _podiumFloors = 5; // 基座算 5 樓，塔身每層 12 樓 = 101

  double _tierWidth(int tier) => 64.0 - tier * 5.0; // 64 → 29，往上內縮

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = celebrating ? accent : dim;

    final floors = celebrating ? 101.0 : progress * 101;

    // 地平線
    canvas.drawLine(
      Offset(8, _baseY),
      Offset(92, _baseY),
      outlinePaint..strokeWidth = 2,
    );

    // 基座（5 樓）
    final podiumRect = Rect.fromLTWH(22, _baseY - _podiumH, 56, _podiumH);
    final podiumFill = _podiumH * (floors / _podiumFloors).clamp(0.0, 1.0);
    if (podiumFill > 0) {
      fillPaint.color = accent.withValues(alpha: 0.85);
      canvas.drawRect(
        Rect.fromLTWH(
          podiumRect.left,
          podiumRect.bottom - podiumFill,
          podiumRect.width,
          podiumFill,
        ),
        fillPaint,
      );
    }
    fillPaint.color = accent.withValues(alpha: 0.05);
    canvas.drawRect(podiumRect, fillPaint);
    canvas.drawRect(podiumRect, outlinePaint);
    _drawPodiumWindows(canvas, floors, fillPaint);

    // 塔身 8 節（每節 12 樓）
    for (var tier = 0; tier < _tiers; tier++) {
      final bottom =
          _baseY - _podiumH - tier * (_tierH + _tierGap);
      final wBottom = _tierWidth(tier);
      final wTop = _tierWidth(tier + 1);
      final path = Path()
        ..moveTo(50 - wBottom / 2, bottom)
        ..lineTo(50 + wBottom / 2, bottom)
        ..lineTo(50 + wTop / 2, bottom - _tierH)
        ..lineTo(50 - wTop / 2, bottom - _tierH)
        ..close();

      final done =
          (floors - _podiumFloors - tier * 12).clamp(0.0, 12.0) / 12.0;
      if (done > 0) {
        canvas.save();
        canvas.clipPath(path);
        fillPaint.color = accent.withValues(alpha: 0.85);
        canvas.drawRect(
          Rect.fromLTWH(0, bottom - _tierH * done, 100, _tierH * done + 1),
          fillPaint,
        );
        canvas.restore();
      }
      fillPaint.color = dim.withValues(alpha: 0.08);
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, outlinePaint);
      _drawTierWindows(canvas, tier, bottom, floors, fillPaint);
    }

    // 尖塔：完工時亮起
    final spireTop = _baseY - _podiumH - _tiers * (_tierH + _tierGap);
    final spirePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = floors >= 101 ? lit : dim;
    canvas.drawLine(Offset(50, spireTop), Offset(50, spireTop - 18), spirePaint);
    if (floors >= 101) {
      fillPaint.color = lit;
      canvas.drawCircle(Offset(50, spireTop - 20), 2.2, fillPaint);
    }

    // 慶祝 ✨
    if (celebrating) {
      _drawSparkle(canvas, Offset(26, 52), 4, fillPaint);
      _drawSparkle(canvas, Offset(74, 34), 3.2, fillPaint);
      _drawSparkle(canvas, Offset(62, 78), 2.6, fillPaint);
    }

    canvas.restore();
  }

  void _drawPodiumWindows(Canvas canvas, double floors, Paint paint) {
    const rows = 3;
    for (var r = 0; r < rows; r++) {
      final floor = r * (5 / rows) + 0.5;
      if (floors < floor) continue;
      paint.color = lit.withValues(alpha: 0.9);
      for (final dx in const [30.0, 42.0, 54.0, 66.0]) {
        canvas.drawCircle(
          Offset(dx, _baseY - _podiumH * (1 - floor / _podiumFloors)),
          1.1,
          paint,
        );
      }
    }
  }

  void _drawTierWindows(
    Canvas canvas,
    int tier,
    double tierBottom,
    double floors,
    Paint paint,
  ) {
    const rows = 3;
    final wBottom = _tierWidth(tier);
    final wTop = _tierWidth(tier + 1);
    for (var r = 0; r < rows; r++) {
      final floorInTier = r + 0.5;
      final globalFloor = _podiumFloors + tier * 12 + floorInTier;
      if (floors < globalFloor) continue;
      final y = tierBottom - _tierH * (floorInTier / rows);
      final w = wBottom + (wTop - wBottom) * (floorInTier / rows);
      paint.color = lit.withValues(alpha: 0.9);
      final count = (w / 9).floor();
      for (var i = 0; i < count; i++) {
        final x = 50 - w / 2 + w * (i + 0.5) / count;
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Paint paint) {
    paint.color = lit;
    canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), paint..strokeWidth = 1.4);
    canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), paint);
    canvas.drawCircle(c, r * 0.35, paint);
  }

  @override
  bool shouldRepaint(_Taipei101Painter old) =>
      old.progress != progress ||
      old.celebrating != celebrating ||
      old.accent != accent;
}
