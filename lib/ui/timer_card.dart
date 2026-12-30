import 'package:material_ui/material_ui.dart';

import '../models/timer_phase.dart';
import '../state/pomodoro_controller.dart';
import 'hourglass.dart';
import 'phase_colors.dart';
import 'work_scene.dart';

/// 行動裝置與 Web：置中卡片介面。
class TimerCard extends StatelessWidget {
  const TimerCard({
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
        return SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.phase == TimerPhase.focus)
                  WorkScene(
                    progress: controller.progress,
                    running: controller.running,
                    isFocus: true,
                    celebrating: controller.celebrating,
                    accent: accent,
                    ink: colorScheme.onSurface.withValues(alpha: 0.85),
                    dim: colorScheme.onSurface.withValues(alpha: 0.22),
                    width: 300,
                    height: 150,
                  )
                else
                  Hourglass(
                    progress: controller.progress,
                    running: controller.running,
                    width: 70,
                    accent: accent,
                    dim: colorScheme.onSurface.withValues(alpha: 0.22),
                  ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    controller.phase.label,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  controller.remainingLabel,
                  style: TextStyle(
                    fontSize: 76,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: colorScheme.onSurface,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 260,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: controller.progress,
                      minHeight: 8,
                      color: accent,
                      backgroundColor: accent.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.icon(
                      onPressed: controller.toggle,
                      icon: Icon(
                        controller.running ? Icons.pause : Icons.play_arrow,
                      ),
                      label: Text(controller.running ? '暫停' : '開始'),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: controller.resetPhase,
                      tooltip: '重設',
                      icon: const Icon(Icons.restart_alt),
                    ),
                    IconButton.filledTonal(
                      onPressed: controller.skipPhase,
                      tooltip: '跳過',
                      icon: const Icon(Icons.skip_next),
                    ),
                    IconButton.filledTonal(
                      onPressed: onOpenSettings,
                      tooltip: '設定',
                      icon: const Icon(Icons.tune),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  '今日完成 🍅 × ${controller.completedFocusCount}',
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
