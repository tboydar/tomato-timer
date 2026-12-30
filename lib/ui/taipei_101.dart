import 'package:flutter/widgets.dart';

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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: body,
    );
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

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    final floors = celebrating ? 101.0 : progress * 101;
    final wire = Color.lerp(const Color(0xFF4F829C), dim, 0.26)!;
    final line = Paint()
      ..color = wire
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.7;
    final blueprint = Paint()..color = wire.withValues(alpha: 0.1);
    final glass = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFF257D8C),
          Color(0xFF6BE0C4),
          Color(0xFF268F98),
          Color(0xFF1C496A),
        ],
      ).createShader(const Rect.fromLTRB(19, 0, 81, 150));
    final glow = Paint()..color = lit;
    final beacon = Paint()..color = accent;
    canvas.drawLine(const Offset(9, 151), const Offset(91, 151), line);

    void section(
      double bottom,
      double height,
      double foot,
      double rim,
      double done,
    ) {
      final y = bottom - height;
      final path = Path()
        ..moveTo(50 - foot, bottom)
        ..lineTo(50 + foot, bottom)
        ..lineTo(50 + rim, y)
        ..lineTo(50 - rim, y)
        ..close();
      canvas.drawPath(path, blueprint);
      if (done > 0) {
        final surface = bottom - height * done;
        canvas.save();
        canvas.clipPath(path);
        canvas.drawRect(Rect.fromLTRB(0, surface, 100, bottom), glass);
        if (done < 1) {
          canvas.drawRect(Rect.fromLTWH(0, surface, 100, 3.5), beacon);
        }
        if (done > 0.65) {
          for (final x in [40.0, 57.0]) {
            canvas.drawRect(
              Rect.fromLTWH(x, bottom - height * 0.58, 4, 4),
              glow,
            );
          }
        }
        canvas.restore();
      }
      canvas.drawPath(
        path,
        line..color = done == 1 ? const Color(0xFF225F72) : wire,
      );
    }

    // 縮到 27 px 時保留每節外擴的輪廓，避免窗格與線框混在一起。
    section(150, 23, 32, 20, (floors / 5).clamp(0.0, 1.0));
    for (int i = 0; i < 8; i++) {
      final w = 29.0 - i * 1.5;
      section(
        126 - 13.0 * i,
        11,
        w - 5,
        w,
        ((floors - 5 - 12 * i) / 12).clamp(0.0, 1.0),
      );
    }
    final finished = floors >= 101;
    canvas.drawLine(
      const Offset(50, 22),
      const Offset(50, 7),
      line
        ..strokeWidth = 4
        ..color = finished ? lit : wire,
    );
    canvas.drawCircle(
      const Offset(50, 7),
      finished ? 5 : 3.5,
      finished ? glow : beacon,
    );
    if (celebrating) {
      for (final c in const [Offset(17, 41), Offset(80, 24), Offset(87, 77)]) {
        canvas.drawLine(c.translate(0, -6), c.translate(0, 6), line);
        canvas.drawLine(c.translate(-5, 0), c.translate(5, 0), line);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Taipei101Painter old) =>
      old.progress != progress ||
      old.celebrating != celebrating ||
      old.accent != accent ||
      old.dim != dim ||
      old.lit != lit;
}
