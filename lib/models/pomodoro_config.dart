import 'timer_phase.dart';

/// 蕃茄鐘的設定（時長、自動開始、音效）。
class PomodoroConfig {
  const PomodoroConfig({
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.roundsBeforeLongBreak = 4,
    this.autoStartNext = true,
    this.soundEnabled = false,
    this.backgroundOpacity = 0.40,
  });

  /// 專注時長（分鐘）。
  final int focusMinutes;

  /// 小歇時長（分鐘）。
  final int shortBreakMinutes;

  /// 長休時長（分鐘）。
  final int longBreakMinutes;

  /// 完成幾輪專注後進入長休。
  final int roundsBeforeLongBreak;

  /// 階段結束後自動開始下一階段。
  final bool autoStartNext;

  /// 階段結束時是否播放提示音（預設關閉，改用可愛的閃爍提醒）。
  final bool soundEnabled;

  /// 橫條背景不透明度：0 = 全透明，1 = 完全不透明（預設 0.40，不擋畫面）。
  final double backgroundOpacity;

  /// 各階段對應的時長。
  Duration durationFor(TimerPhase phase) => Duration(
        minutes: switch (phase) {
          TimerPhase.focus => focusMinutes,
          TimerPhase.shortBreak => shortBreakMinutes,
          TimerPhase.longBreak => longBreakMinutes,
        },
      );

  PomodoroConfig copyWith({
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? roundsBeforeLongBreak,
    bool? autoStartNext,
    bool? soundEnabled,
    double? backgroundOpacity,
  }) {
    return PomodoroConfig(
      focusMinutes: focusMinutes ?? this.focusMinutes,
      shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
      longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
      roundsBeforeLongBreak: roundsBeforeLongBreak ?? this.roundsBeforeLongBreak,
      autoStartNext: autoStartNext ?? this.autoStartNext,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      backgroundOpacity:
          (backgroundOpacity ?? this.backgroundOpacity).clamp(0.05, 1.0),
    );
  }
}
