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
  static const _kCompletedFocusCount = 'completedFocusCount';
  static const _kCompletedCountDate = 'completedCountDate';

  PomodoroConfig loadConfig() => PomodoroConfig(
        focusMinutes: _prefs.getInt(_kFocusMinutes) ?? 25,
        shortBreakMinutes: _prefs.getInt(_kShortBreakMinutes) ?? 5,
        longBreakMinutes: _prefs.getInt(_kLongBreakMinutes) ?? 15,
        roundsBeforeLongBreak: _prefs.getInt(_kRoundsBeforeLongBreak) ?? 4,
        autoStartNext: _prefs.getBool(_kAutoStartNext) ?? true,
        soundEnabled: _prefs.getBool(_kSoundEnabled) ?? false,
        backgroundOpacity:
            (_prefs.getDouble(_kBackgroundOpacity) ?? 0.40).clamp(0.05, 1.0),
      );

  Future<void> saveConfig(PomodoroConfig config) async {
    await _prefs.setInt(_kFocusMinutes, config.focusMinutes);
    await _prefs.setInt(_kShortBreakMinutes, config.shortBreakMinutes);
    await _prefs.setInt(_kLongBreakMinutes, config.longBreakMinutes);
    await _prefs.setInt(_kRoundsBeforeLongBreak, config.roundsBeforeLongBreak);
    await _prefs.setBool(_kAutoStartNext, config.autoStartNext);
    await _prefs.setBool(_kSoundEnabled, config.soundEnabled);
    await _prefs.setDouble(_kBackgroundOpacity, config.backgroundOpacity);
  }

  int loadCompletedFocusCount() => _prefs.getInt(_kCompletedFocusCount) ?? 0;

  String loadCompletedCountDate() => _prefs.getString(_kCompletedCountDate) ?? '';

  Future<void> saveProgress(int count, String dateKey) async {
    await _prefs.setInt(_kCompletedFocusCount, count);
    await _prefs.setString(_kCompletedCountDate, dateKey);
  }
}
