part of 'work_scene.dart';

/// 休息活動的前景與道具，沿用工作時的關節、服裝和表情繪製。
extension _ActiveBreak on _Workshop {
  void _activeWorker() {
    // 穿過門檻時往景深處走。人完全進門後，門片才改畫在前面。
    final depth = pose.inside;
    if (depth == 1 && pose.opening == 0) return;
    canvas.save();
    if (depth > 0) {
      canvas.translate(258, 117 - 18 * depth);
      canvas.scale(1 - 0.27 * depth);
      canvas.translate(-258, -117);
    }
    _shadow(pose.ground, 27, 5.5, 0.32 * stand);
    _body();
    _arms();
    _head();
    canvas.restore();
    if (pose.praise > 0) _calfTip();
  }

  void _flexCalf(Offset knee, Offset heel) {
    final tension = pose.calf;
    final mid = Offset.lerp(knee, heel, 0.43)!;
    final muscle = Rect.fromCenter(
      center: mid,
      width: 4.4 + 3.3 * tension,
      height: 10,
    );
    canvas.save();
    canvas.translate(mid.dx, mid.dy);
    canvas.rotate((heel - knee).direction - math.pi / 2);
    final rect = muscle.shift(-mid);
    canvas.drawOval(
      rect,
      _gradient(rect, [
        ink,
        _mix(ink, _gold, tension),
        _mix(ink, const Color(0xFFFF8948), tension),
        ink,
      ], across: true),
    );
    canvas.restore();
    if (tension > 0.55) {
      final mark = mid.translate(-7, -3 * tension);
      final color = const Color(0xFFE98826)
          .withValues(alpha: (tension - 0.55) / 0.45);
      _line(mark.translate(-2, 2), mark, 1.5, color);
      _line(mark, mark.translate(2, 2), 1.5, color);
    }
  }

  void _calfTip() {
    final amount = pose.praise;
    canvas.save();
    canvas.translate(181, 21 + 5 * (1 - amount));
    canvas.scale(0.88 + 0.12 * amount);
    const bubble = Rect.fromLTRB(-36, -10, 36, 10);
    final color = _mix(accent, _navy, 0.38);
    final fill = _fill(color.withValues(alpha: amount));
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubble, const Radius.circular(10)),
      fill,
    );
    canvas.drawPath(
      Path()..addPolygon(const [
        Offset(-27, 8),
        Offset(-29, 14),
        Offset(-19, 8),
      ], true),
      fill,
    );
    final text = TextPainter(
      text: TextSpan(
        text: '💪 小腿肌 +1',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          height: 1.15,
          color: _white.withValues(alpha: amount),
          fontFamily: 'PingFang TC',
          fontFamilyFallback: const ['Apple Color Emoji'],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    canvas.scale(math.min(1.0, 63 / text.width));
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    text.dispose();
    canvas.restore();
    _star(const Offset(139, 18), 4 * amount, _gold);
    _star(const Offset(221, 12), 3 * amount, _gold);
  }

  void _doorway() {
    final reveal = pose.door;
    canvas.save();
    canvas.translate(258, 106);
    canvas.scale(reveal);
    canvas.translate(-258, -106);
    _shadow(const Offset(258, 106), 33, 6, 0.28);
    const frame = Rect.fromLTRB(231, 4, 285, 106);
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(5)),
      _gradient(frame, const [
        Color(0xFF86CFCA),
        Color(0xFF408D94),
        Color(0xFF265772),
      ]),
    );
    const opening = Rect.fromLTRB(235, 25, 281, 104);
    canvas.drawRect(opening, _gradient(opening, [ink, _slate]));
    _line(const Offset(233, 105), const Offset(283, 105), 2.8, _navy);
    _restroomSign();
    if (pose.inside < 1) _doorPanel();
    canvas.restore();
  }

  void _restroomSign() {
    // 直接畫雙人圖示，避免小尺寸 emoji 因系統字型而缺字。
    const sign = Rect.fromLTRB(242, 6, 274, 23);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sign, const Radius.circular(4)),
      _fill(_navy),
    );
    _line(const Offset(258, 9), const Offset(258, 20), 0.8, _slate);
    for (final x in [251.0, 265.0]) {
      final color = x < 258 ? const Color(0xFF98EBF1) : const Color(0xFFFFC4A1);
      canvas.drawCircle(Offset(x, 10.3), 1.55, _fill(color));
      _line(Offset(x, 13.4), Offset(x, 16), 3.4, color);
      for (final side in [-1, 1]) {
        _line(
          Offset(x + side * 1.0, 13.5),
          Offset(x + side * 2.9, 16.2),
          1.45,
          color,
        );
        _line(
          Offset(x + side * 1.15, 16.5),
          Offset(x + side * 1.15, 20),
          1.45,
          color,
        );
      }
      if (x > 258) _line(Offset(x - 2, 17.4), Offset(x + 2, 17.4), 1.55, color);
    }
  }

  void _doorPanel() {
    final point = pose.doorPoint;
    List<Offset> panel(double margin, double top, double bottom) => [
      point(margin, top),
      point(1 - margin, top),
      point(1 - margin, bottom),
      point(margin, bottom),
    ];
    const teal = Color(0xFF3B9797);
    _face(panel(0, 0, 1), const Color(0xFF99E4D4), teal);
    for (final (top, bottom) in const [(0.06, 0.44), (0.56, 0.94)]) {
      _face(panel(0.1, top, bottom), teal, const Color(0xFF8AD8C9));
      _line(
        point(0.1, bottom),
        point(0.9, bottom),
        0.9,
        const Color(0xFFB5F1DA),
      );
    }
    _line(point(0, 0), point(0, 1), 1.3, const Color(0xFF276477));
    final knob = point(0.1, 0.5);
    canvas.drawCircle(knob.translate(0, 0.8), 2.9, _fill(_navy));
    canvas.drawCircle(knob, 2.5, _fill(_gold));
    canvas.drawCircle(knob.translate(-0.6, -0.7), 1, _fill(_cream));
    final occupied = pose.inside * (1 - pose.opening);
    canvas.drawCircle(point(0.5, 0.5), 2.7, _fill(_navy));
    canvas.drawCircle(
      point(0.5, 0.5),
      1.9,
      _fill(_mix(const Color(0xFFAEF7C5), const Color(0xFFFF7B75), occupied)),
    );
  }
}
