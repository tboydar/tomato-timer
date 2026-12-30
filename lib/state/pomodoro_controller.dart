import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/pomodoro_config.dart';
import '../models/timer_phase.dart';
import '../services/alert_service.dart';
import '../services/preferences_service.dart';

/// 蕃茄鐘核心狀態機：專注 → 小歇（× n-1）→ 長休，循環播放。
class PomodoroController extends ChangeNotifier {
  PomodoroController({
    required PreferencesService preferences,
    required AlertService alerts,
  })  : _preferences = preferences,
        _alerts = alerts {
    config = preferences.loadConfig();
    completedFocusCount = preferences.loadCompletedFocusCount();
    if (preferences.loadCompletedCountDate() != todayKey()) {
      completedFocusCount = 0;
    }
    phase = TimerPhase.focus;
    remaining = config.durationFor(phase);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  final PreferencesService _preferences;
  final AlertService _alerts;

  late PomodoroConfig config;
  late TimerPhase phase;
  late Duration remaining;
  bool running = false;
  int completedFocusCount = 0;

  /// 階段自動結束後的短暫慶祝狀態（介面會閃爍 🎉）。
  bool get celebrating => _celebrating;
  bool _celebrating = false;
  Timer? _celebrateTimer;

  Timer? _ticker;

  static String todayKey([DateTime? now]) {
    final day = now ?? DateTime.now();
    return '${day.year}-${day.month}-${day.day}';
  }

  /// 目前階段的總時長（給進度條用）。
  Duration get totalForPhase => config.durationFor(phase);

  /// `mm:ss` 格式的倒數。
  String get remainingLabel {
    final minutes = remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// 視窗標題 / 瀏覽器分頁標題。
  String get windowTitle => '${phase.emoji} $remainingLabel · ${phase.label} · 蕃茄鐘';

  /// 進度 0.0 → 1.0。
  double get progress {
    final total = totalForPhase.inSeconds;
    if (total == 0) return 0;
    return 1 - remaining.inSeconds / total;
  }

  void start() {
    if (running) return;
    running = true;
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    running = false;
    notifyListeners();
  }

  void toggle() => running ? pause() : start();

  /// 把目前階段重設回滿格，並停止計時。
  void resetPhase() {
    running = false;
    remaining = config.durationFor(phase);
    notifyListeners();
  }

  /// 手動跳過目前階段（不計蕃茄、不播音效）。
  void skipPhase() {
    _advance(countProgress: false);
    notifyListeners();
  }

  /// 套用新設定：保存起來；若沒在計時，立刻套用新的時長。
  Future<void> updateConfig(PomodoroConfig newConfig) async {
    config = newConfig;
    await _preferences.saveConfig(config);
    if (!running) {
      remaining = config.durationFor(phase);
    }
    notifyListeners();
  }

  /// 每秒由 timer 呼叫；測試也可以直接呼叫。
  @visibleForTesting
  void tick() {
    if (!running) return;
    if (remaining > Duration.zero) {
      remaining -= const Duration(seconds: 1);
    }
    if (remaining <= Duration.zero) {
      _advance(countProgress: true);
    }
    notifyListeners();
  }

  void _advance({required bool countProgress}) {
    if (countProgress) {
      if (config.soundEnabled) {
        unawaited(_alerts.chime());
      }
      if (phase == TimerPhase.focus) {
        completedFocusCount += 1;
        unawaited(_preferences.saveProgress(completedFocusCount, todayKey()));
      }
      // 閃爍慶祝 2 秒
      _celebrating = true;
      _celebrateTimer?.cancel();
      _celebrateTimer = Timer(const Duration(seconds: 2), () {
        _celebrating = false;
        notifyListeners();
      });
    }
    final next = _nextPhase();
    phase = next;
    remaining = config.durationFor(next);
    running = countProgress && config.autoStartNext;
  }

  TimerPhase _nextPhase() {
    if (phase != TimerPhase.focus) return TimerPhase.focus;
    final finished = completedFocusCount;
    return finished > 0 && finished % config.roundsBeforeLongBreak == 0
        ? TimerPhase.longBreak
        : TimerPhase.shortBreak;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _celebrateTimer?.cancel();
    super.dispose();
  }
}
