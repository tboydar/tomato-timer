import 'package:flutter_test/flutter_test.dart';
import 'package:tomato_timer/ui/src/break_activity.dart';

void main() {
  test('每 15 秒回座再切換，滿一分鐘重新走動', () {
    for (final (i, activity) in BreakActivity.values.indexed) {
      final start = i * 15.0;
      expect(BreakPose(start + 6).activity, activity);
      for (final t in [start, start + 14.99]) {
        final pose = BreakPose(t);
        expect(pose.stand, 0);
        expect(pose.distance, 0);
        expect(pose.door, 0);
        expect(pose.facing, 1);
      }
    }
    expect(BreakPose(66).distance, BreakPose(6).distance);
  });

  test('走路時雙腳輪流離地，另一腳站穩，轉身後沿原路回座', () {
    final right = BreakPose(4.9);
    final left = BreakPose(5.4);
    expect(right.heel(-1).dy, lessThan(left.heel(-1).dy - 5));
    expect(left.heel(1).dy, lessThan(right.heel(1).dy - 5));
    expect(right.heel(1).dx, closeTo(BreakPose(5).heel(1).dx, 0.001));
    expect(left.heel(-1).dx, closeTo(BreakPose(5.5).heel(-1).dx, 0.001));
    expect(right.facing, 1);
    expect(BreakPose(10).facing, -1);
    expect(BreakPose(8).distance, greaterThan(BreakPose(10).distance));
    expect(BreakPose(13).distance, 0);
  });

  test('踮腳固定鞋尖並抬起腳跟，深蹲則全腳掌著地', () {
    final flat = BreakPose(19);
    final raised = BreakPose(20);
    final crouch = BreakPose(48.25);
    for (final side in [-1, 1]) {
      expect(raised.toe(side), flat.toe(side));
      expect(raised.heel(side).dy, lessThan(flat.heel(side).dy - 5));
      expect(crouch.toe(side), flat.toe(side));
      expect(crouch.heel(side), flat.heel(side));
      expect(crouch.knee(side).dx, greaterThan(flat.knee(side).dx));
    }
    expect(raised.praise, 1);
    expect(flat.praise, 0);
    expect(raised.hip.dy, lessThan(flat.hip.dy));
    expect(crouch.hip.dy, greaterThan(flat.hip.dy + 12));
    expect(BreakPose(49.5).hip, flat.hip);
  });

  test('先握門把，再進門、關門、停留、開門走出，最後回座', () {
    final push = BreakPose(34.4);
    expect(push.hand(-1), push.doorPoint(0.1, 0.5));
    expect(push.opening, inExclusiveRange(0, 1));
    for (final second in [35.5, 39.5]) {
      final crossing = BreakPose(second);
      expect(crossing.inside, inExclusiveRange(0, 1));
      expect(crossing.opening, 1);
    }
    for (final second in [36.6, 38.5]) {
      final closed = BreakPose(second);
      expect(closed.inside, 1);
      expect(closed.opening, 0);
    }
    expect(BreakPose(41).inside, 0);
    expect(BreakPose(41).facing, -1);
    expect(BreakPose(44.9).stand, 0);
  });
}
