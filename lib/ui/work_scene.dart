import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'hourglass.dart';
import 'src/break_activity.dart';

part 'work_scene_break.dart';

/// 3D 工作場景 🏗️（自製迷你 3D 引擎：透視投影 + 分層繪製）
///
/// 中央是戴安全帽的火柴工人在書桌前工作：
/// - 專注：打字動畫，左邊的台北 101 隨進度一節一節長高
/// - 休息：走動、踮腳、上洗手間和深蹲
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
    this.onTap,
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

  /// 點擊場景（例如緊湊模式點了展開大視圖）。
  final VoidCallback? onTap;

  @override
  State<WorkScene> createState() => _WorkSceneState();
}

class _WorkSceneState extends State<WorkScene>
    with SingleTickerProviderStateMixin {
  late final _motion = _Motion(this);

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    _motion.sync(widget, animate, BreakClock.of(context));
    final scene = SizedBox(
      width: widget.width,
      height: widget.height,
      child: FittedBox(
        child: SizedBox(
          width: 300,
          height: 130,
          child: Stack(
            alignment: Alignment.topLeft,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _ScenePainter(widget, _motion)),
                ),
              ),
              if (!widget.isFocus)
                Positioned(
                  left: 28,
                  bottom: 27,
                  child: IgnorePointer(
                    child: Hourglass(
                      progress: widget.progress,
                      running: widget.running && animate,
                      width: 48,
                      accent: widget.accent,
                      dim: widget.dim,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (widget.onTap == null) return scene;
    return GestureDetector(onTap: widget.onTap, child: scene);
  }
}

/// 時鐘直接通知 CustomPainter。暫停或開啟「減少動態效果」時不排動畫幀。
class _Motion extends ChangeNotifier {
  _Motion(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double time = 0;
  double relax = 0;
  double cheer = 0;
  double _restTarget = 0;
  double _cheerTarget = 0;
  double floorPulse = 0;
  int _floor = 0;

  double breakSeconds = 0;
  double _lastProgress = 0;

  void sync(WorkScene scene, bool animate, Duration? elapsed) {
    final resting = !scene.isFocus && !scene.celebrating;
    // 入場、重設時對齊秒數，正常倒數只推進畫格時間，保留不足一秒的步伐。
    if (!resting || !animate) {
      breakSeconds = 0;
    } else if (_restTarget == 0 || scene.progress < _lastProgress) {
      breakSeconds = math.max(0, elapsed?.inMicroseconds ?? 0) / 1e6;
    }
    _lastProgress = scene.progress;
    final floor = (scene.progress * 101).floor();
    if (_ticker.isActive && scene.isFocus && floor > _floor) floorPulse = 1;
    _floor = floor;
    _restTarget = resting ? 1 : 0;
    _cheerTarget = scene.celebrating ? 1 : 0;
    if (animate && (scene.running || scene.celebrating)) {
      if (!_ticker.isActive) {
        _last = Duration.zero;
        _ticker.start();
      }
    } else {
      _ticker.stop();
      relax = _restTarget;
      cheer = _cheerTarget;
      floorPulse = 0;
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    // 限制置頂小動畫的重繪頻率，避免 120 Hz 螢幕上不必要的耗電。
    if (dt < 0.03) return;
    _last = elapsed;
    time += dt;
    if (_restTarget == 1) breakSeconds += dt;
    relax += (_restTarget - relax) * (1 - math.exp(-6 * dt));
    cheer += (_cheerTarget - cheer) * (1 - math.exp(-10 * dt));
    floorPulse = math.max(0, floorPulse - dt * 1.45);
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.motion) : super(repaint: motion);

  final WorkScene scene;
  final _Motion motion;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _Workshop(canvas, scene, motion).draw();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}

const _white = Color(0xFFFFFFFF);
const _navy = Color(0xFF263852);
const _slate = Color(0xFF506883);
const _gold = Color(0xFFFFB52C);
const _cream = Color(0xFFFFF4CF);

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

/// 世界座標：x 向右，y 向上，z 朝向觀察者。固定相機略往下看。
Offset _p(double x, double y, double z) {
  final depth = x * 0.396 + z * 0.918;
  final scale = 535 / (540 - depth * 0.957 - y * 0.29);
  return Offset(
    150 + (x * 0.918 - z * 0.396) * scale,
    99 + (depth * 0.29 - y * 0.957) * scale,
  );
}

class _Workshop {
  _Workshop(this.canvas, this.scene, this.motion);
  final Canvas canvas;
  final WorkScene scene;
  final _Motion motion;

  double get t => motion.time;
  static final _seated = BreakPose(0);
  late final pose = motion.breakSeconds == 0
      ? _seated
      : BreakPose(motion.breakSeconds);
  late final stand = pose.stand;
  late final ink = _mix(_navy, scene.ink, 0.2).withValues(alpha: 1);
  late final accent = scene.accent;
  late final blueprint = _mix(const Color(0xFF417798), scene.dim, 0.12);
  late final stretch = _stretch();
  late final lean = math.max(motion.relax, stretch) * (1 - motion.cheer);
  late final hop = math.sin(t * 7).abs() * 5 * motion.cheer;
  late final working = (1 - lean) * (1 - motion.cheer);
  late final breath = math.sin(t * 2.5) * 1.1;
  late final rhythm = t * 15 + math.sin(t * 4.2) * 1.3;
  late final typing = working * (math.sin(t * 2.4) * 2 + 1.45).clamp(0.0, 1.0);

  double _stretch() {
    final phase = (t % 20 - 16) / 2.8;
    if (phase < 0 || phase > 1) return 0;
    return Curves.easeInOut.transform(math.sin(phase * math.pi));
  }

  void draw() {
    _floor();
    if (scene.isFocus) _tower();
    if (pose.door > 0) _doorway();
    _plant();
    // 工人起身走到前景，桌椅向景深處退，保留腳下的活動空間。
    canvas.save();
    if (stand > 0) {
      canvas.translate(225, 66);
      canvas.scale(1 - 0.28 * stand);
      canvas.translate(-225, -66 - 8 * stand);
    }
    if (stand > 0) _deskShadows();
    _chair();
    _deskLegs(-19);
    if (stand == 0) _body();
    _deskLegs(20);
    _desktop();
    canvas.restore();

    if (stand == 0) {
      _arms();
      _head();
    } else {
      _activeWorker();
    }
    if (pose.inside == 1) _doorPanel();
    if (scene.celebrating) {
      for (final (x, y, phase) in const [
        (85.0, 22.0, 0.0),
        (175.0, 14.0, 2.0),
        (206.0, 26.0, 4.0),
        (71.0, 47.0, 1.0),
      ]) {
        _star(Offset(x, y), 4 + math.sin(t * 7 + phase) * 2, _gold);
      }
    }
  }

  Paint _fill(Color color) => Paint()..color = color;

  Paint _gradient(Rect rect, List<Color> colors, {bool across = false}) =>
      Paint()
        ..shader = LinearGradient(
          begin: across ? Alignment.centerLeft : Alignment.topCenter,
          end: across ? Alignment.centerRight : Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect);

  void _line(Offset a, Offset b, double width, Color color) => canvas.drawLine(
    a,
    b,
    _fill(color)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );

  void _face(List<Offset> points, Color light, Color dark) {
    final path = Path()..addPolygon(points, true);
    canvas.drawPath(path, _gradient(path.getBounds(), [light, dark]));
  }

  void _shadow(Offset center, double rx, double ry, [double alpha = 0.23]) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(rx, ry);
    const bounds = Rect.fromLTRB(-1, -1, 1, 1);
    canvas.drawOval(
      bounds,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _navy.withValues(alpha: alpha),
            _navy.withValues(alpha: 0),
          ],
        ).createShader(bounds),
    );
    canvas.restore();
  }

  void _star(Offset c, double r, Color color) {
    final path = Path()..moveTo(c.dx, c.dy - r);
    for (final corner in [
      Offset(r, 0),
      Offset(0, r),
      Offset(-r, 0),
      Offset(0, -r),
    ]) {
      path.quadraticBezierTo(c.dx, c.dy, c.dx + corner.dx, c.dy + corner.dy);
    }
    canvas.drawPath(path, _fill(color));
  }

  void _floor() {
    // 同一透視平面上疊一層橢圓漸淡的網格，遠處自然消失。
    canvas.save();
    canvas.translate(150, 94);
    canvas.scale(1, 0.24);
    Offset grid(double x, double z) {
      final pt = _p(x, 0, z);
      return Offset(pt.dx - 150, (pt.dy - 94) / 0.24);
    }

    final mesh = Path();
    void edge(Offset a, Offset b) => mesh
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy);
    for (double i = -216; i <= 216; i += 18) {
      edge(grid(i, -216), grid(i, 216));
      edge(grid(-216, i), grid(216, i));
    }
    const bounds = Rect.fromLTRB(-150, -150, 150, 150);
    final tint = _mix(blueprint, scene.dim, 0.35);
    canvas.drawPath(
      mesh,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = RadialGradient(
          colors: [
            tint.withValues(alpha: 0.22),
            tint.withValues(alpha: 0.14),
            tint.withValues(alpha: 0),
          ],
          stops: const [0, 0.65, 1],
        ).createShader(bounds),
    );
    canvas.restore();
    if (stand == 0) _deskShadows();
    _shadow(const Offset(54, 101), 32, 8);
    if (pose.door == 0) {
      _shadow(const Offset(258, 102), 26, 6);
      _shadow(const Offset(256, 101), 13, 3, 0.32);
    }
  }

  void _deskShadows() {
    _shadow(const Offset(158, 101), 83, 16, 0.16);
    _shadow(const Offset(128, 98), 31, 8);
  }

  // 各節由下而上外擴。線稿、玻璃和施工面的四個角共用相同投影。
  void _tower() {
    const jade = Color(0xFF238D94), mint = Color(0xFF9AF5DA);
    const deep = Color(0xFF235572);
    final floors = scene.celebrating
        ? 101.0
        : scene.progress.clamp(0.0, 1.0) * 101;
    final wire = blueprint.withValues(alpha: 0.68);
    Offset point(double x, double y, double z) => _p(x - 88, y, z + 44);
    List<Offset> ring(double y, double w) => [
      point(-w, y, w),
      point(w, y, w),
      point(w, y, -w),
      point(-w, y, -w),
    ];

    void section(
      double y,
      double height,
      double foot,
      double rim,
      double done,
    ) {
      final base = ring(y, foot);
      final top = ring(y + height, rim);
      final built = ring(y + height * done, foot + (rim - foot) * done);
      for (var side = 0; side < 2; side++) {
        final a = side, b = side + 1;
        if (done < 1) {
          final draft = [built[a], built[b], top[b], top[a]];
          final path = Path()..addPolygon(draft, true);
          canvas.drawPath(
            path,
            _fill(blueprint.withValues(alpha: side == 0 ? 0.07 : 0.16)),
          );
          canvas.drawPath(
            path,
            _fill(wire)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.72,
          );
          if (side == 0) {
            _line(
              Offset.lerp(built[a], built[b], 0.5)!,
              Offset.lerp(top[a], top[b], 0.5)!,
              0.5,
              wire,
            );
          }
        }
        if (done == 0) continue;
        _face(
          [base[a], base[b], built[b], built[a]],
          side == 0 ? const Color(0xFF63D5C0) : jade,
          side == 0 ? jade : deep,
        );
        for (var column = 1; column < (side == 0 ? 5 : 2); column++) {
          final u = column / (side == 0 ? 5 : 2);
          final bottom = Offset.lerp(base[a], base[b], u)!;
          final end = Offset.lerp(built[a], built[b], u)!;
          _line(bottom, end, 0.65, deep.withValues(alpha: 0.62));
          if (done > 0.55 && (column + y.round()) % 3 == 0) {
            _line(
              Offset.lerp(bottom, end, 0.36)!,
              Offset.lerp(bottom, end, 0.64)!,
              1.3,
              _cream,
            );
          }
        }
        _line(base[a], base[b], 0.9, deep);
        _line(built[a], built[b], 1, done < 1 ? _gold : mint);
      }
      if (done > 0) {
        _face(built, mint, jade);
        _line(built[0], built[1], 1.1, done < 1 ? _gold : mint);
      }
    }

    section(0, 15, 14, 9, (floors / 5).clamp(0.0, 1.0));
    for (int i = 0; i < 8; i++) {
      final w = 11.4 - i * 0.46;
      section(
        15 + i * 8.0,
        8,
        w - 2.1,
        w,
        ((floors - 5 - i * 12) / 12).clamp(0.0, 1.0),
      );
    }
    final finished = floors >= 101;
    section(79, 5, 4, 3, finished ? 1 : 0);
    final tip = point(0, 92, 0);
    _line(point(0, 84, 0), tip, 1.3, finished ? _gold : wire);
    if (finished) {
      _star(tip, 4 + math.sin(t * 6), _gold);
      canvas.drawCircle(tip, 1.3, _fill(_cream));
    } else if (scene.running) {
      final h = floors < 5 ? floors * 3 : 15 + (floors - 5) * 8 / 12;
      final radius = floors < 5
          ? 14 - floors
          : 9.3 -
                ((floors - 5) / 12).floor() * 0.46 +
                (floors - 5) % 12 * 2.1 / 12;
      final marker = point(math.sin(t * 1.9) * radius, h, radius);
      final pulse = motion.floorPulse;
      canvas.drawCircle(marker, 1.55, _fill(_gold));
      if (pulse > 0) {
        _star(marker.translate(0, -7 * (1 - pulse)), 5 * pulse, _gold);
        canvas.drawCircle(
          marker,
          8 * (1 - pulse),
          _fill(_gold.withValues(alpha: pulse))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
  }

  void _chair() {
    const teal = Color(0xFF327B88), edge = Color(0xFF7ACDC2);
    final post = _p(-29, 6, 0);
    _line(_p(-29, 20, 0), post, 4, _slate);
    for (final (x, z) in const [
      (-43.0, -7.0),
      (-16.0, -8.0),
      (-44.0, 8.0),
      (-18.0, 9.0),
    ]) {
      final end = _p(x, 2.5, z);
      _line(post, end, 2.8, _slate);
      canvas.drawCircle(end, 2.5, _fill(ink));
    }
    _line(_p(-31, 20, 0), _p(-44, 20, 0), 3, ink);
    _line(_p(-44, 20, 0), _p(-48, 43, 0), 3, ink);
    canvas.save();
    final back = _p(-47, 36, 0);
    canvas.translate(back.dx, back.dy);
    canvas.rotate(-0.19);
    const cushion = Rect.fromLTWH(-6, -14, 15, 25);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cushion, const Radius.circular(6)),
      _gradient(cushion, [edge, teal, _navy], across: true),
    );
    canvas.restore();
    final seat = Rect.fromCenter(center: _p(-28, 20, 0), width: 35, height: 9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(seat, const Radius.circular(5)),
      _gradient(seat, [edge, teal, _navy]),
    );
  }

  void _deskLegs(double z) {
    for (final x in [19.0, 62.0]) {
      final foot = _p(x, 1, z);
      _shadow(foot.translate(1, 1), 9, 2.6, 0.35);
      _line(_p(x, 35, z), foot, 5, ink);
      _line(_p(x - 1, 34, z), _p(x - 1, 4, z), 1.6, _slate);
      _line(_p(x, 3, z), foot, 4.8, const Color(0xFFBC754E));
    }
  }

  void _desktop() {
    const oak = Color(0xFFDE8A51), walnut = Color(0xFF995038);
    final left = _p(-1, 38, 25), right = _p(70, 38, 25), back = _p(70, 38, -25);
    _face([left, right, _p(70, 33, 25), _p(-1, 33, 25)], oak, walnut);
    _face([right, back, _p(70, 33, -25), _p(70, 33, 25)], walnut, oak);
    _face(
      [left, right, back, _p(-1, 38, -25)],
      const Color(0xFFFFE5B3),
      const Color(0xFFF6AA66),
    );
    _line(left, right, 1.1, _cream);
    for (final z in [-17.0, 16.0]) {
      _line(_p(0, 38, z), _p(69, 38, z), 0.65, oak.withValues(alpha: 0.5));
    }

    // 窄邊框螢幕、底座及反射光。
    final stand = _p(37, 38, -4);
    _shadow(stand, 21, 3);
    _line(stand.translate(-9, 0), stand.translate(9, 0), 2.4, ink);
    _line(stand, stand.translate(0, -8), 4, _slate);
    final screen = Rect.fromCenter(
      center: _p(37, 57, -5),
      width: 43,
      height: 27,
    );
    canvas.save();
    canvas.translate(screen.center.dx, screen.center.dy);
    canvas.rotate(-0.055);
    final bezel = screen.shift(-screen.center);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bezel, const Radius.circular(3)),
      _gradient(bezel, [_slate, ink]),
    );
    final glass = bezel.deflate(2.3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glass, const Radius.circular(1.4)),
      _gradient(glass, [ink, const Color(0xFF316483)]),
    );
    _line(
      const Offset(-16, -8),
      const Offset(-3, -8),
      1.3,
      const Color(0xFF91EFE9),
    );
    for (var i = 0; i < 4; i++) {
      final y = -4 + i * 3.5;
      final start = i.isOdd ? -10.0 : -14.0;
      _line(
        Offset(start, y),
        Offset(start + 5, y),
        1.35,
        i.isOdd ? _gold : const Color(0xFFFF927A),
      );
      _line(
        Offset(start + 8, y),
        Offset(start + 14 + i * 2, y),
        1.35,
        const Color(0xFF93DDE8),
      );
    }
    if (scene.running && t % 1 < 0.56) {
      _line(const Offset(13, 5), const Offset(13, 8), 1, _cream);
    }
    _face(
      [
        glass.topRight,
        glass.bottomRight,
        const Offset(3, 11),
        const Offset(13, -11),
      ],
      const Color(0x30FFFFFF),
      const Color(0x04FFFFFF),
    );
    canvas.restore();

    _face(
      [_p(1, 39, -12), _p(19, 39, -12), _p(19, 39, 16), _p(1, 39, 16)],
      _slate,
      ink,
    );
    for (var x = 4.0; x < 19; x += 4) {
      _line(_p(x, 39, -10), _p(x, 39, 13), 0.9, const Color(0xFF94BACD));
    }
    _mug(_p(60, 38, 12));
  }

  void _mug(Offset base) {
    _shadow(base, 10, 2.5);
    final cup = Rect.fromCenter(
      center: base.translate(0, -5),
      width: 11,
      height: 10,
    );
    canvas.drawCircle(
      cup.centerRight,
      3.2,
      _fill(accent)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cup, const Radius.circular(2.5)),
      _gradient(cup, [
        _mix(_cream, accent, 0.45),
        accent,
        _mix(accent, ink, 0.35),
      ], across: true),
    );
    final rim = Rect.fromCenter(center: cup.topCenter, width: 11, height: 3.6);
    canvas.drawOval(rim, _fill(_cream));
    canvas.drawOval(rim.deflate(0.85), _fill(const Color(0xFF803C2A)));
    _star(cup.center, 2.6, _cream);
  }

  late final hip = _blendPose(
    _p(-26, 25 + hop, 0),
    pose.hip,
  ).translate(0, -7 * pose.transfer);
  late final shoulder = _blendPose(
    _p(-21 - 12 * lean, 46 + breath + hop, 0),
    pose.shoulder.translate(0, breath * 0.55),
  ).translate(5 * pose.transfer, -6 * pose.transfer);
  late final nod = (math.sin(2.4 * t) + 0.25 * math.sin(rhythm)) * working;
  late final head = _blendPose(
    _p(-21 - 14 * lean, 63 + breath + hop - nod, 0),
    pose.head.translate(0, breath * 0.72),
  ).translate(11 * pose.transfer, -5 * pose.transfer);

  Offset _blendPose(Offset seated, Offset standing) =>
      stand == 0 ? seated : Offset.lerp(seated, standing, stand)!;

  void _joint(Offset a, Offset b, double width) {
    _line(a, b, width, ink);
    _line(
      a.translate(-0.7, -0.7),
      b.translate(-0.7, -0.7),
      width * 0.35,
      _slate,
    );
  }

  void _body() {
    for (final side in [-1, 1]) {
      final foot = _p(-6 + lean * 7, 4 + hop, side * 9.0);
      final heel = pose.moveFoot(foot, pose.heel(side), side);
      final toe = pose.moveFoot(foot.translate(7, 0), pose.toe(side), side);
      final knee = _blendPose(
        _p(-7 + lean * 3, 22 + hop, side * 7.0),
        pose.knee(side),
      ).translate(-2 * pose.transfer, -4 * pose.transfer);
      _joint(hip, knee, 5.2);
      _joint(knee, heel, 4.4);
      if (pose.calf > 0) _flexCalf(knee, heel);
      _line(heel, toe, 7, ink);
      _line(
        heel.translate(-pose.facing, 2),
        toe.translate(2 * pose.facing, 2),
        1.7,
        _gold,
      );
    }
    _line(shoulder, head, 6, ink);
    _line(hip, shoulder, 14, ink);
    final vest = Rect.fromPoints(hip, shoulder).inflate(5);
    canvas.drawLine(
      hip.translate(0, -3),
      shoulder,
      _gradient(vest, [_gold, accent])
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 15,
    );
    final stripe = Offset.lerp(hip, shoulder, 0.35)!;
    _line(stripe.translate(-6, -1), stripe.translate(6, 1), 2.6, _cream);
  }

  void _arms() {
    for (final side in [-1, 1]) {
      final reach = side == 1 ? -1.0 : 1.0;
      final tap = (1 + math.sin(rhythm + side * 1.55)) * 1.65 * typing;
      final joint = shoulder.translate(reach * 5, reach * -1.8);
      final elbow = _p(-11, 36 + tap * 0.55, side * 12.0);
      final wrist = _p(7 + math.cos(rhythm) * typing, 42 + tap, side * 9.0);
      final raised = motion.cheer;
      final arm = Offset.lerp(elbow, head.translate(reach * 24, 8), lean)!;
      final hand = Offset.lerp(wrist, head.translate(reach * 18, -7), lean)!;
      final bend = _blendPose(
        Offset.lerp(arm, head.translate(reach * 23, 5), raised)!,
        pose.elbow(side),
      );
      final end = _blendPose(
        Offset.lerp(hand, head.translate(reach * 28, -12 - hop), raised)!,
        pose.hand(side),
      );
      _joint(joint, bend, 4.5);
      _joint(bend, end, 4);
      _line(joint, Offset.lerp(joint, bend, 0.29)!, 7, accent);
      canvas.drawCircle(end, 3.9, _fill(ink));
      canvas.drawCircle(end, 3.1, _fill(_gold));
      canvas.drawCircle(end.translate(-0.7, -1.2), 1.5, _fill(_cream));
    }
  }

  void _head() {
    canvas.save();
    canvas.translate(head.dx, head.dy);
    final tilt = 0.09 + nod * 0.07 - lean * 0.36 - motion.cheer * 0.16;
    canvas.rotate(
      tilt * (1 - stand) + pose.tilt * stand + 0.24 * pose.transfer,
    );
    const face = Rect.fromLTRB(-15, -14, 15, 15);
    canvas.drawOval(
      face,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.46),
          radius: 0.92,
          colors: [_slate, ink, const Color(0xFF14213A)],
        ).createShader(face),
    );
    final smile = motion.cheer > 0.45 || pose.calf > 0.8 || pose.squat > 0.86;
    final blink = (t + 0.8) % 4.1 < 0.14 || lean * (1 - stand) > 0.6 || smile;
    // 轉身時五官與徽章沿帽緣移動，保持頭部輪廓完整。
    final turn = (pose.facing - 1) / 2;
    canvas.save();
    canvas.translate(8 * turn, 0);
    for (final x in [-1.5, 10.0]) {
      if (blink) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, 4.7), width: 4.2, height: 4.5),
          math.pi,
          math.pi,
          false,
          _fill(_cream)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.45
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 3.5), width: 3.1, height: 5.2),
          _fill(_cream),
        );
        canvas.drawCircle(Offset(x - 0.25, 2.4), 0.95, _fill(_white));
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x < 0 ? -5 : 11, 7.6),
          width: 4,
          height: 1.95,
        ),
        _fill(const Color(0xFFFF948B)),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: const Offset(4.5, 6.8),
        width: smile ? 6 : 4,
        height: smile ? 7 : 4,
      ),
      0.15,
      math.pi - 0.3,
      smile,
      _fill(_cream)
        ..style = smile ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
    // 安全帽的凸脊、帽簷與番茄徽章。
    const crown = Rect.fromLTRB(-17, -20, 17, 13);
    const amber = Color(0xFFDD6B1A);
    canvas.drawArc(
      crown,
      math.pi,
      math.pi,
      true,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.38, -0.68),
          radius: 0.78,
          colors: [_cream, Color(0xFFFFD143), _gold, amber],
        ).createShader(crown),
    );
    const ridge = Rect.fromLTWH(-2, -21, 6, 13);
    canvas.drawRRect(
      RRect.fromRectAndRadius(ridge, const Radius.circular(3)),
      _gradient(ridge, [_cream, _gold], across: true),
    );
    _line(const Offset(-11, -12), const Offset(-13, -8), 1.9, _cream);
    canvas.translate(4 * turn, 0);
    _line(const Offset(-15, -2.1), const Offset(19, -2.1), 5, amber);
    _line(const Offset(-16, -3.4), const Offset(19, -3.4), 4.4, _gold);
    _line(const Offset(-15, -4.7), const Offset(17, -4.7), 0.85, _cream);
    final badge = Offset(6 + turn * 8, -10);
    canvas.drawCircle(badge, 4.5, _fill(_cream));
    canvas.drawCircle(
      badge.translate(0, 0.55),
      2.85,
      _fill(const Color(0xFFEC5248)),
    );
    _line(
      badge.translate(-1.5, -2.3),
      badge.translate(0.9, -1.65),
      1.4,
      const Color(0xFF23825B),
    );
    canvas.restore();
  }

  void _plant() {
    const pine = Color(0xFF167265),
        leaf = Color(0xFF45B283),
        lime = Color(0xFFABE688);
    canvas.save();
    final base = _p(100, 0, -35);
    canvas.translate(base.dx + pose.door * 34, base.dy + pose.door * 3);
    canvas.scale(1 - pose.door * 0.61);
    if (pose.door > 0) {
      _shadow(const Offset(2, 1), 26, 6);
      _shadow(Offset.zero, 13, 3, 0.32);
    }
    final sway = math.sin(t * 1.8) * 0.055;
    for (final (angle, length, color) in const [
      (-0.53, 29.0, pine),
      (0.56, 33.0, leaf),
      (0.0, 40.0, leaf),
      (-1.02, 24.0, leaf),
      (0.99, 25.0, pine),
      (-0.18, 23.0, pine),
    ]) {
      canvas.save();
      canvas.translate(0, -14);
      canvas.rotate(angle + sway);
      final tip = Offset(0, -length);
      final outline = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-12, -length * 0.68, 0, -length)
        ..quadraticBezierTo(11, -length * 0.68, 0, 0);
      canvas.drawPath(
        outline,
        _gradient(outline.getBounds(), [_mix(lime, color, 0.3), color, pine]),
      );
      _line(Offset.zero, tip * 0.82, 0.8, lime.withValues(alpha: 0.65));
      canvas.restore();
    }
    final pot = Path()
      ..moveTo(-12, -16)
      ..lineTo(12, -16)
      ..lineTo(9, -2)
      ..quadraticBezierTo(0, 3, -9, -2)
      ..close();
    canvas.drawPath(
      pot,
      _gradient(pot.getBounds(), const [
        Color(0xFFFFD39C),
        Color(0xFFF58D60),
        Color(0xFFAC4F42),
      ], across: true),
    );
    const lip = Rect.fromLTWH(-13, -19, 26, 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(lip, const Radius.circular(2)),
      _gradient(lip, const [_cream, Color(0xFFE8895E)]),
    );
    canvas.restore();
  }
}
