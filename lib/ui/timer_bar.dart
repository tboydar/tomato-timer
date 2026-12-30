import 'package:flutter/material.dart';

import '../models/timer_phase.dart';
import '../services/window_service.dart';
import '../state/pomodoro_controller.dart';
import 'phase_colors.dart';

/// 桌面版：釘在螢幕最上方的置頂橫條（緊湊版）。
///
/// 沒有標題列，整條都可拖曳移動；雙擊可開始 / 暫停；
/// 時間到時背景會可愛地閃爍 🎉。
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
        return _FlashBackground(
          controller: controller,
          accent: accent,
          surface: colorScheme.surface,
          child: Stack(
            children: [
              Positioned(
                left: 12,
                right: 4,
                top: 0,
                bottom: 2,
                child: Row(
                  children: [
                    Text(
                      controller.phase.emoji,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      controller.celebrating
                          ? '${controller.phase.label} 🎉'
                          : controller.phase.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Center(
                        child: Text(
                          controller.remainingLabel,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: accent,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    _barIcon(
                      controller.running ? Icons.pause : Icons.play_arrow,
                      tooltip: controller.running ? '暫停' : '開始',
                      onPressed: controller.toggle,
                      accent: accent,
                      filled: true,
                    ),
                    _barIcon(
                      Icons.restart_alt,
                      tooltip: '重設',
                      onPressed: controller.resetPhase,
                    ),
                    _barIcon(
                      Icons.skip_next,
                      tooltip: '跳過',
                      onPressed: controller.skipPhase,
                    ),
                    _barIcon(
                      Icons.tune,
                      tooltip: '設定',
                      onPressed: onOpenSettings,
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
                  minHeight: 2,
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

  Widget _barIcon(
    IconData icon, {
    required String tooltip,
    VoidCallback? onPressed,
    Color? accent,
    bool filled = false,
  }) {
    const density = VisualDensity(horizontal: -4, vertical: -4);
    if (filled) {
      return IconButton.filledTonal(
        onPressed: onPressed,
        tooltip: tooltip,
        visualDensity: density,
        iconSize: 18,
        icon: Icon(icon),
      );
    }
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      visualDensity: density,
      iconSize: 18,
      icon: Icon(icon),
    );
  }
}

/// 時間到時，背景以階段色輕輕閃爍幾下 🎉
class _FlashBackground extends StatefulWidget {
  const _FlashBackground({
    required this.controller,
    required this.accent,
    required this.surface,
    required this.child,
  });

  final PomodoroController controller;
  final Color accent;
  final Color surface;
  final Widget child;

  @override
  State<_FlashBackground> createState() => _FlashBackgroundState();
}

class _FlashBackgroundState extends State<_FlashBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(_FlashBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
      _sync();
    }
  }

  void _sync() {
    if (widget.controller.celebrating) {
      _flash.repeat(reverse: true);
    } else {
      _flash.stop();
      _flash.value = 0;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) {
        final base = Color.alphaBlend(
          widget.accent.withValues(alpha: 0.10),
          widget.surface,
        );
        final lit = Color.alphaBlend(
          widget.accent.withValues(alpha: 0.38),
          widget.surface,
        );
        return ColoredBox(
          color: Color.lerp(base, lit, _flash.value)!,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
