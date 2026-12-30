import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/pomodoro_config.dart';
import '../services/window_service.dart';
import '../state/pomodoro_controller.dart';

/// 設定面板：桌面版直接展開在置頂橫條裡；行動 / Web 用 bottom sheet。
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    super.key,
    required this.controller,
    this.onClose,
  });

  final PomodoroController controller;
  final VoidCallback? onClose;

  void _update(PomodoroConfig Function(PomodoroConfig config) updater,
      {bool persist = true}) {
    unawaited(controller
        .updateConfig(updater(controller.config), persist: persist));
    // 原生玻璃強度跟著最新設定即時變化
    unawaited(WindowService.setGlassStrength(
        controller.config.backgroundOpacity));
  }

  @override
  Widget build(BuildContext context) {
    // 只聽 config：倒數每秒的 notify 不會重建整個設定面板。
    return ValueListenableBuilder<PomodoroConfig>(
      valueListenable: controller.configListenable,
      builder: (context, config, _) {
        final colorScheme = Theme.of(context).colorScheme;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
              child: Row(
                children: [
                  Text(
                    '設定',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  if (onClose != null)
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: '關閉設定',
                      onPressed: onClose,
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  _DurationTile(
                    label: '專注時長',
                    minutes: config.focusMinutes,
                    min: 5,
                    max: 60,
                    onChanged: (m) => _update(
                      (c) => c.copyWith(focusMinutes: m),
                      persist: false,
                    ),
                    onChangeEnd: (m) =>
                        _update((c) => c.copyWith(focusMinutes: m)),
                  ),
                  _DurationTile(
                    label: '小歇時長',
                    minutes: config.shortBreakMinutes,
                    min: 1,
                    max: 15,
                    onChanged: (m) => _update(
                      (c) => c.copyWith(shortBreakMinutes: m),
                      persist: false,
                    ),
                    onChangeEnd: (m) =>
                        _update((c) => c.copyWith(shortBreakMinutes: m)),
                  ),
                  _DurationTile(
                    label: '長休時長',
                    minutes: config.longBreakMinutes,
                    min: 10,
                    max: 40,
                    onChanged: (m) => _update(
                      (c) => c.copyWith(longBreakMinutes: m),
                      persist: false,
                    ),
                    onChangeEnd: (m) =>
                        _update((c) => c.copyWith(longBreakMinutes: m)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('自動開始下一階段'),
                    value: config.autoStartNext,
                    onChanged: (v) => _update((c) => c.copyWith(autoStartNext: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('階段結束播放音效'),
                    value: config.soundEnabled,
                    onChanged: (v) => _update((c) => c.copyWith(soundEnabled: v)),
                  ),
                  // 背景透明度只在桌面版有作用（TimerBar），行動/Web 隱藏
                  if (WindowService.isDesktop)
                    _OpacityTile(
                      opacity: config.backgroundOpacity,
                      onChanged: (v) => _update(
                        (c) => c.copyWith(backgroundOpacity: v),
                        persist: false,
                      ),
                      onChangeEnd: (v) =>
                          _update((c) => c.copyWith(backgroundOpacity: v)),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text(
                      '完成 ${config.roundsBeforeLongBreak} 輪專注後，會自動安排一次長休。',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 背景不透明度調整：越透明越不擋畫面。
class _OpacityTile extends StatelessWidget {
  const _OpacityTile({
    required this.opacity,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final double opacity;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final percent = (opacity * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, left: 4),
          child: Row(
            children: [
              const Text('背景不透明度'),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$percent %',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        Slider(
          value: opacity.clamp(0.05, 1.0),
          min: 0.05,
          max: 1.0,
          divisions: 19,
          label: '$percent %',
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            '越透明越不擋畫面，但文字對比會降低。',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ),
      ],
    );
  }
}

class _DurationTile extends StatelessWidget {
  const _DurationTile({
    required this.label,
    required this.minutes,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final int minutes;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, left: 4),
          child: Row(
            children: [
              Text(label),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$minutes 分',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        Slider(
          value: minutes.toDouble().clamp(min.toDouble(), max.toDouble()),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          label: '$minutes 分',
          onChanged: (v) => onChanged(v.round()),
          onChangeEnd: (v) => onChangeEnd(v.round()),
        ),
      ],
    );
  }
}
