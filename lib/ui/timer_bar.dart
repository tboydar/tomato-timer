import 'package:flutter/material.dart';

import '../models/timer_phase.dart';
import '../services/window_service.dart';
import '../state/pomodoro_controller.dart';
import 'phase_colors.dart';

/// 桌面版：釘在螢幕最上方的置頂橫條。
///
/// 沒有標題列，整條都可拖曳移動；雙擊可開始 / 暫停。
class TimerBar extends StatelessWidget {
  const TimerBar({
    super.key,
    required this.controller,
    this.onOpenSettings,
  });

  final PomodoroController controller;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final accent = phaseColor(controller.phase);
        final background = Color.alphaBlend(
          accent.withValues(alpha: 0.10),
          colorScheme.surface,
        );
        return GestureDetector(
          onPanStart: (_) => WindowService.startDragging(),
          onDoubleTap: controller.toggle,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: background)),
              Positioned(
                left: 14,
                right: 8,
                top: 0,
                bottom: 3,
                child: Row(
                  children: [
                    Text(
                      controller.phase.emoji,
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      controller.phase.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Center(
                        child: Text(
                          controller.remainingLabel,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: accent,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: controller.toggle,
                      tooltip: controller.running ? '暫停' : '開始',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        controller.running ? Icons.pause : Icons.play_arrow,
                      ),
                    ),
                    IconButton(
                      onPressed: controller.resetPhase,
                      tooltip: '重設',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.restart_alt),
                    ),
                    IconButton(
                      onPressed: controller.skipPhase,
                      tooltip: '跳過',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.skip_next),
                    ),
                    IconButton(
                      onPressed: onOpenSettings,
                      tooltip: '設定',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.tune),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LinearProgressIndicator(
                  value: controller.progress,
                  minHeight: 3,
                  color: accent,
                  backgroundColor: Colors.transparent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
