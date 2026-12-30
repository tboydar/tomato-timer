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
    required this._alerts,
  }) : _preferences = preferences {
    config = preferences.loadConfig().normalized();
    configListenable.value = config;
    completedFocusCount = preferences.loadCompletedFocusCount();
    _countDateKey = preferences.loadCompletedCountDate();
    if (_countDateKey != todayKey()) {
      completedFocusCount = 0;
      _countDateKey = todayKey();
    }
    phase = TimerPhase.focus;
    remaining = config.durationFor(phase);
  }

  final PreferencesService _preferences;
  final AlertService _alerts;

  late PomodoroConfig config;
  late TimerPhase phase;
  late Duration remaining;
  bool running = false;
  int completedFocusCount = 0;

  /// 記分日期的記憶體真相：換日判斷不能依賴非同步寫入的偏好檔
  ///（測試的同步 tick 迴圈、或磁碟寫入延遲都會讓它讀到舊值）。
  String _countDateKey = '';

  /// 設定面板只聽這個，倒數每秒的 notify 不會重建整個面板。
  final ValueNotifier<PomodoroConfig> configListenable =
      ValueNotifier<PomodoroConfig>(const PomodoroConfig());

  /// 階段自動結束後的短暫慶祝狀態（介面會閃爍 🎉）。
  bool get celebrating => _celebrating;
  bool _celebrating = false;

  /// 慶祝時「剛結束」的階段：介面用它決定顯示完工的塔或滴完的沙漏，
  /// 而不是用已切換到下一階段的 [phase] 反推。
  TimerPhase? get celebratedPhase => _celebratedPhase;
  TimerPhase? _celebratedPhase;
  Timer? _celebrateTimer;

  /// 只在計時中存在；暫停即取消，不空轉喚醒。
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

  /// 進度 0.0 → 1.0。設定中途改小時長也保證不超出範圍。
  double get progress {
    final total = totalForPhase.inSeconds;
    if (total <= 0) return 0;
    return (1 - remaining.inSeconds / total).clamp(0.0, 1.0);
  }

  void start() {
    if (running) return;
    running = true;
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => tick());
    notifyListeners();
  }

  void pause() {
    if (!running) return;
    running = false;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
  }

  void toggle() => running ? pause() : start();

  /// 把目前階段重設回滿格，並停止計時。
  void resetPhase() {
    _cancelCelebration();
    running = false;
    _ticker?.cancel();
    _ticker = null;
    remaining = config.durationFor(phase);
    notifyListeners();
  }

  /// 手動跳過目前階段（不計蕃茄、不播音效）。
  void skipPhase() {
    _cancelCelebration();
    _advance(countProgress: false);
    notifyListeners();
  }

  /// 套用新設定。[persist] 為 false 時只更新記憶體（滑桿拖動中用，
  /// 避免每格都寫檔），拖完由 onChangeEnd 呼叫 persist 版本。
  Future<void> updateConfig(
    PomodoroConfig newConfig, {
    bool persist = true,
  }) async {
    config = newConfig.normalized();
    configListenable.value = config;
    if (!running) {
      remaining = config.durationFor(phase);
    }
    notifyListeners();
    if (persist) {
      await _preferences.saveConfig(config);
    }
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
        // App 開著過夜：記分前先換日重置，避免把昨天的蕃茄算進今天。
        if (_countDateKey != todayKey()) {
          completedFocusCount = 0;
          _countDateKey = todayKey();
        }
        completedFocusCount += 1;
        unawaited(
          _preferences.saveProgress(completedFocusCount, _countDateKey),
        );
      }
      // 閃爍慶祝 2 秒
      _celebrating = true;
      _celebratedPhase = phase;
      _celebrateTimer?.cancel();
      _celebrateTimer = Timer(const Duration(seconds: 2), () {
        _celebrating = false;
        _celebratedPhase = null;
        notifyListeners();
      });
    }
    final next = _nextPhase();
    phase = next;
    remaining = config.durationFor(next);
    running = countProgress && config.autoStartNext;
    if (running && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    } else if (!running) {
      // 階段自然結束（autoStartNext=false）或手動跳過也會轉為暫停，
      // 同樣停掉 ticker，維持「只在計時中存在」的約定。
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _cancelCelebration() {
    _celebrateTimer?.cancel();
    _celebrateTimer = null;
    _celebrating = false;
    _celebratedPhase = null;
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
    unawaited(_alerts.dispose());
    configListenable.dispose();
    super.dispose();
  }
}
