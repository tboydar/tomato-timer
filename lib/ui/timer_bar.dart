import 'package:flutter/material.dart';

import '../models/timer_phase.dart';
import '../services/window_service.dart';
import '../state/pomodoro_controller.dart';
import 'hourglass.dart';
import 'phase_colors.dart';
import 'taipei_101.dart';
import 'work_scene.dart';

/// 桌面版：釘在螢幕最上方的置頂橫條（透明背景，不擋畫面）。
///
/// 緊湊模式：左邊小圖（蓋 101 / 沙漏）＋倒數＋控制按鈕。
/// 展開模式：中央 3D 火柴工人工作場景，左邊 101 隨進度長高；
/// 左上角保留 macOS 紅綠燈按鈕區域。
class TimerBar extends StatelessWidget {
  const TimerBar({
    super.key,
    required this.controller,
    this.expanded = false,
    this.onOpenSettings,
    this.onToggleExpanded,
  });

  final PomodoroController controller;
  final bool expanded;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onToggleExpanded;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final accent = phaseColor(controller.phase);
        final dim = colorScheme.onSurface.withValues(alpha: 0.22);
        final ink = colorScheme.onSurface.withValues(alpha: 0.85);
        final isFocus = controller.phase == TimerPhase.focus;
        final progress = controller.progress;

        Widget content;
        if (expanded) {
          content = _FlashBackground(
            controller: controller,
            accent: accent,
            child: Column(
              children: [
                // 頂部資訊列（左邊 86px 淨空給 macOS 紅綠燈）
                SizedBox(
                  height: 30,
                  child: Row(
                    children: [
                      const SizedBox(width: 86),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(controller.phase.emoji,
                                  style: const TextStyle(fontSize: 14)),
                              const SizedBox(width: 5),
                              Text(
                                controller.celebrating
                                    ? '${controller.phase.label} 🎉'
                                    : controller.phase.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      colorScheme.onSurface.withValues(alpha: 0.7),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                controller.remainingLabel,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (isFocus) ...[
                                const SizedBox(width: 10),
                                Text(
                                  '${(progress * 101).floor()} / 101 樓',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: accent.withValues(alpha: 0.85),
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 46),
                    ],
                  ),
                ),
                // 3D 場景：左右留白，按鈕直欄靠右
                Expanded(
                  child: Stack(
                    children: [
                      Positioned(
                        left: 58,
                        right: 58,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: WorkScene(
                            progress: progress,
                            running: controller.running,
                            isFocus: isFocus,
                            celebrating: controller.celebrating,
                            accent: accent,
                            ink: ink,
                            dim: dim,
                            width: 300,
                            height: 132,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 5,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _barIcon(
                                controller.running
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                tooltip: controller.running ? '暫停' : '開始',
                                onPressed: controller.toggle,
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
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 2,
                  color: accent,
                  backgroundColor: Colors.transparent,
                ),
              ],
            ),
          );
        } else {
          // 緊湊模式
          final viz = isFocus
              ? Taipei101(
                  progress: progress,
                  celebrating: controller.celebrating,
                  width: 27,
                  accent: accent,
                  dim: dim,
                  onTap: onToggleExpanded,
                )
              : Hourglass(
                  progress: progress,
                  running: controller.running,
                  width: 27,
                  accent: accent,
                  dim: dim,
                  onTap: onToggleExpanded,
                );
          content = _FlashBackground(
            controller: controller,
            accent: accent,
            child: Stack(
              children: [
                Positioned(
                  left: 12,
                  right: 4,
                  top: 0,
                  bottom: 2,
                  child: Row(
                    children: [
                      viz,
                      const SizedBox(width: 6),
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
                    value: progress,
                    minHeight: 2,
                    color: accent,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ],
            ),
          );
        }
        // 整條可拖曳移動視窗；雙擊開始 / 暫停。
        return GestureDetector(
          onPanStart: (_) => WindowService.startDragging(),
          onDoubleTap: controller.toggle,
          child: content,
        );
      },
    );
  }

  Widget _barIcon(
    IconData icon, {
    required String tooltip,
    VoidCallback? onPressed,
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
/// 平時是半透明底，不擋住底下的畫面。
class _FlashBackground extends StatefulWidget {
  const _FlashBackground({
    required this.controller,
    required this.accent,
    required this.child,
  });

  final PomodoroController controller;
  final Color accent;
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
        // 半透明底：靜止 62% 白 + 一點階段色；慶祝時閃到更亮
        final base = Color.alphaBlend(
          widget.accent.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: 0.62),
        );
        final lit = Color.alphaBlend(
          widget.accent.withValues(alpha: 0.32),
          Colors.white.withValues(alpha: 0.78),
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
