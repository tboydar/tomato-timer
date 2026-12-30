import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pomodoro_config.dart';

/// 把設定與每日進度存進各平台的本地儲存。
///
/// macOS/Windows: 各自的偏好儲存；iOS/Android: NSUserDefaults / SharedPreferences；
/// Web: localStorage。
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kFocusMinutes = 'focusMinutes';
  static const _kShortBreakMinutes = 'shortBreakMinutes';
  static const _kLongBreakMinutes = 'longBreakMinutes';
  static const _kRoundsBeforeLongBreak = 'roundsBeforeLongBreak';
  static const _kAutoStartNext = 'autoStartNext';
  static const _kSoundEnabled = 'soundEnabled';
  static const _kBackgroundOpacity = 'backgroundOpacity';
  static const _kExpanded = 'expanded';
  static const _kCompletedFocusCount = 'completedFocusCount';
  static const _kCompletedCountDate = 'completedCountDate';

  /// 防呆讀取 double：偏好檔可能被外部工具寫成字串或 int
  ///（例如 `defaults write -string`），直接 getDouble 會炸掉整個 app。
  double _safeDouble(String key, double fallback) {
    try {
      final v = _prefs.get(key);
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
    } catch (_) {}
    return fallback;
  }

  PomodoroConfig loadConfig() => PomodoroConfig(
        focusMinutes: _prefs.getInt(_kFocusMinutes) ?? 25,
        shortBreakMinutes: _prefs.getInt(_kShortBreakMinutes) ?? 5,
        longBreakMinutes: _prefs.getInt(_kLongBreakMinutes) ?? 15,
        roundsBeforeLongBreak: _prefs.getInt(_kRoundsBeforeLongBreak) ?? 4,
        autoStartNext: _prefs.getBool(_kAutoStartNext) ?? true,
        soundEnabled: _prefs.getBool(_kSoundEnabled) ?? false,
        backgroundOpacity:
            _safeDouble(_kBackgroundOpacity, 0.40).clamp(0.0, 1.0),
      );

  /// 寫入失敗（磁碟滿、平台限制）不應炸回呼叫端：記憶體狀態已更新，
  /// 失敗只影響持久化，記 log 便於追蹤。
  ///
  /// 注意：各 key 逐一寫入、非 atomic，中途失敗會留下新舊混雜的
  /// 持久化狀態（下次啟動 [loadConfig] 會還原出混合設定）。
  /// 治本做法是整包 config 存成單一 JSON key。
  Future<void> saveConfig(PomodoroConfig config) async {
    try {
      await _prefs.setInt(_kFocusMinutes, config.focusMinutes);
      await _prefs.setInt(_kShortBreakMinutes, config.shortBreakMinutes);
      await _prefs.setInt(_kLongBreakMinutes, config.longBreakMinutes);
      await _prefs.setInt(
          _kRoundsBeforeLongBreak, config.roundsBeforeLongBreak);
      await _prefs.setBool(_kAutoStartNext, config.autoStartNext);
      await _prefs.setBool(_kSoundEnabled, config.soundEnabled);
      await _prefs.setDouble(_kBackgroundOpacity, config.backgroundOpacity);
    } catch (e, st) {
      debugPrint('設定保存失敗：$e\n$st');
    }
  }

  int loadCompletedFocusCount() => _prefs.getInt(_kCompletedFocusCount) ?? 0;

  String loadCompletedCountDate() => _prefs.getString(_kCompletedCountDate) ?? '';

  Future<void> saveProgress(int count, String dateKey) async {
    try {
      await _prefs.setInt(_kCompletedFocusCount, count);
      await _prefs.setString(_kCompletedCountDate, dateKey);
    } catch (e, st) {
      debugPrint('進度保存失敗：$e\n$st');
    }
  }

  bool loadExpanded() => _prefs.getBool(_kExpanded) ?? false;

  Future<void> saveExpanded(bool expanded) async {
    try {
      await _prefs.setBool(_kExpanded, expanded);
    } catch (e, st) {
      debugPrint('展開狀態保存失敗：$e\n$st');
    }
  }
}
