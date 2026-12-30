/// 蕃茄鐘的三種階段。
enum TimerPhase { focus, shortBreak, longBreak }

extension TimerPhaseX on TimerPhase {
  /// 介面顯示用的名稱。
  String get label => switch (this) {
        TimerPhase.focus => '專注',
        TimerPhase.shortBreak => '小歇',
        TimerPhase.longBreak => '長休',
      };

  /// 介面顯示用的 emoji。
  String get emoji => switch (this) {
        TimerPhase.focus => '🍅',
        TimerPhase.shortBreak => '☕️',
        TimerPhase.longBreak => '🌴',
      };
}
