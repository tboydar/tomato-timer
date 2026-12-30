import 'package:material_ui/material_ui.dart';

import '../models/timer_phase.dart';
import '../services/window_service.dart';
import '../state/pomodoro_controller.dart';
import 'hourglass.dart';
import 'phase_colors.dart';
import 'src/break_activity.dart';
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
        final accent = phaseColor(controller.phase);
        final progress = controller.progress.clamp(0.0, 1.0);
        final isFocus = controller.phase == TimerPhase.focus;
        // 倒數已經切到下一階段，慶祝的兩秒仍顯示上一座完工的塔或翻轉中的沙漏。
        final showTower = controller.celebrating ? !isFocus : isFocus;
        final visualProgress = controller.celebrating ? 1.0 : progress;
        const ink = Color(0xFF293A52);
        final dim = ink.withValues(alpha: 0.22);
        final primary = Color.lerp(accent, ink, 0.16)!;
        final phase = Text(
          controller.celebrating
              ? '${controller.phase.label} 🎉'
              : controller.phase.label,
          style: const TextStyle(
            color: ink,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        );
        final timer = Text(
          controller.remainingLabel,
          style: TextStyle(
            color: primary,
            height: 1.05,
            fontSize: expanded ? 19 : 25,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
        final controls = Flex(
          direction: expanded ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          children: [
            _barIcon(
              controller.running ? Icons.pause : Icons.play_arrow,
              tooltip: controller.running ? '暫停' : '開始',
              onPressed: controller.toggle,
              fill: primary,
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
            _barIcon(Icons.tune, tooltip: '設定', onPressed: onOpenSettings),
          ],
        );

        final Widget content;
        if (expanded) {
          content = Column(
            children: [
              // 這整列在場景外，左上角 86 × 30 只繪製視窗的半透明底色。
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
                            Text(
                              controller.phase.emoji,
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(width: 5),
                            phase,
                            const SizedBox(width: 12),
                            timer,
                            if (isFocus) ...[
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.layers_outlined,
                                size: 15,
                                color: Color(0xFF266D78),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${(progress * 101).floor()} / 101 樓',
                                style: const TextStyle(
                                  color: Color(0xFF266D78),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 50,
                      child: onToggleExpanded == null
                          ? null
                          : _barIcon(
                              Icons.keyboard_arrow_up_rounded,
                              tooltip: '收合',
                              onPressed: onToggleExpanded,
                            ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    const SizedBox(width: 18),
                    Expanded(
                      child: Center(
                        child: BreakClock(
                          elapsed:
                              controller.totalForPhase - controller.remaining,
                          child: WorkScene(
                            progress: visualProgress,
                            running: controller.running,
                            isFocus: showTower,
                            celebrating: controller.celebrating,
                            accent: accent,
                            ink: ink,
                            dim: dim,
                            width: 332,
                            height: 144,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 50,
                      child: FittedBox(fit: BoxFit.scaleDown, child: controls),
                    ),
                  ],
                ),
              ),
            ],
          );
        } else {
          final viz = showTower
              ? Taipei101(
                  progress: visualProgress,
                  celebrating: controller.celebrating,
                  width: 27,
                  accent: accent,
                  dim: dim,
                  onTap: onToggleExpanded,
                )
              : Hourglass(
                  progress: visualProgress,
                  running: controller.running,
                  width: 27,
                  accent: accent,
                  dim: dim,
                  onTap: onToggleExpanded,
                );
          content = Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                SizedBox(width: 40, child: Center(child: viz)),
                const SizedBox(width: 4),
                phase,
                Expanded(
                  child: Center(
                    child: FittedBox(fit: BoxFit.scaleDown, child: timer),
                  ),
                ),
                controls,
              ],
            ),
          );
        }
        return GestureDetector(
          onPanStart: (_) => WindowService.startDragging(),
          onDoubleTap: controller.toggle,
          child: _FlashBackground(
            controller: controller,
            accent: accent,
            child: Column(
              children: [
                Expanded(child: content),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 2,
                  color: accent,
                  backgroundColor: Colors.transparent,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _barIcon(
    IconData icon, {
    required String tooltip,
    VoidCallback? onPressed,
    Color? fill,
  }) {
    return SizedBox.square(
      dimension: expanded ? 35 : 38,
      child: Center(
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: fill,
            foregroundColor: fill == null
                ? const Color(0xFF34465E)
                : Colors.white,
            iconSize: fill == null ? 19 : 21,
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(30),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ),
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
        // 半透明底：不透明度可在設定調整（預設 40%，不擋畫面）
        final o = widget.controller.config.backgroundOpacity
            .clamp(0.05, 1.0);
        final base = Color.alphaBlend(
          widget.accent.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: o),
        );
        final lit = Color.alphaBlend(
          widget.accent.withValues(alpha: 0.32),
          Colors.white.withValues(alpha: (o + 0.16).clamp(0.0, 1.0)),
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
