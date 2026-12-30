import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/alert_service.dart';
import 'services/preferences_service.dart';
import 'services/window_service.dart';
import 'state/pomodoro_controller.dart';
import 'ui/settings_panel.dart';
import 'ui/timer_bar.dart';
import 'ui/timer_card.dart';

const _seedColor = Color(0xFFE53935);

/// Web 版 CanvasKit 沒有中文字型，需帶 Noto Sans TC；
/// 只建立一次，避免每次 build 重複取字。
final String? _webFontFamily =
    kIsWeb ? GoogleFonts.notoSansTc().fontFamily : null;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences =
      PreferencesService(await SharedPreferences.getInstance());
  // 桌面平台：先把視窗設定成「螢幕最上方、永遠置頂」的透明玻璃小橫條
  // （玻璃強度跟著設定的背景不透明度）
  await WindowService.init(
    glassStrength: preferences.loadConfig().backgroundOpacity,
  );
  final controller = PomodoroController(
    preferences: preferences,
    alerts: AudioAlertService(),
  );
  runApp(TomatoTimerApp(
    controller: controller,
    preferences: preferences,
    initialExpanded: preferences.loadExpanded(),
  ));
}

class TomatoTimerApp extends StatelessWidget {
  const TomatoTimerApp({
    super.key,
    required this.controller,
    this.preferences,
    this.initialExpanded = false,
  });

  final PomodoroController controller;
  final PreferencesService? preferences;
  final bool initialExpanded;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '蕃茄鐘 Tomato Timer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        // Web 版 CanvasKit 沒有系統字型備援，中文字需帶 Noto Sans TC
        fontFamily: _webFontFamily,
        colorScheme: ColorScheme.fromSeed(seedColor: _seedColor),
        scaffoldBackgroundColor:
            WindowService.isDesktop ? Colors.transparent : null,
      ),
      home: TimerHomePage(
        controller: controller,
        preferences: preferences,
        initialExpanded: initialExpanded,
      ),
    );
  }
}

class TimerHomePage extends StatefulWidget {
  const TimerHomePage({
    super.key,
    required this.controller,
    this.preferences,
    this.initialExpanded = false,
  });

  final PomodoroController controller;
  final PreferencesService? preferences;
  final bool initialExpanded;

  @override
  State<TimerHomePage> createState() => _TimerHomePageState();
}

class _TimerHomePageState extends State<TimerHomePage> {
  bool _settingsOpen = false;
  late bool _expanded = widget.initialExpanded;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncTitle);
    _syncTitle();
    // 記住的展開狀態：啟動就把視窗撐高
    if (widget.initialExpanded && WindowService.isDesktop) {
      unawaited(WindowService.setSize(const Size(420, 180)));
    }
  }

  @override
  void didUpdateWidget(TimerHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncTitle);
      widget.controller.addListener(_syncTitle);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTitle);
    super.dispose();
  }

  /// 讓倒數同步顯示在視窗標題（桌面）/ 分頁標題（Web）。
  void _syncTitle() {
    final title = widget.controller.windowTitle;
    unawaited(WindowService.setTitle(title));
    if (kIsWeb) {
      SystemChrome.setApplicationSwitcherDescription(
        ApplicationSwitcherDescription(
          label: title,
          primaryColor: _seedColor.toARGB32(),
        ),
      );
    }
  }

  /// 展開 / 收合大視圖（看 101 施工或沙漏更清楚），狀態記住下次啟動沿用。
  Future<void> _toggleExpanded() async {
    if (!WindowService.isDesktop) return;
    setState(() => _expanded = !_expanded);
    unawaited(widget.preferences?.saveExpanded(_expanded));
    await WindowService.setSize(Size(420, _expanded ? 180 : 60));
  }

  Future<void> _openSettings() async {
    if (WindowService.isDesktop) {
      // 把置頂橫條暫時拉高，塞進設定面板。
      await WindowService.setSize(const Size(420, 360));
      setState(() => _settingsOpen = true);
    } else {
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => SettingsPanel(
          controller: widget.controller,
          onClose: () => Navigator.of(context).maybePop(),
        ),
      );
    }
  }

  Future<void> _closeSettings() async {
    if (WindowService.isDesktop) {
      setState(() => _settingsOpen = false);
      await WindowService.setSize(Size(420, _expanded ? 180 : 60));
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (WindowService.isDesktop) {
      return Scaffold(
        body: _settingsOpen
            ? Container(
                // 設定面板需要多一點遮蔽才看得清楚
                color: Theme.of(context)
                    .colorScheme
                    .surface
                    .withValues(alpha: 0.88),
                child: SettingsPanel(
                  controller: widget.controller,
                  onClose: _closeSettings,
                ),
              )
            : TimerBar(
                controller: widget.controller,
                expanded: _expanded,
                onOpenSettings: _openSettings,
                onToggleExpanded: _toggleExpanded,
              ),
      );
    }
    return Scaffold(
      body: TimerCard(
        controller: widget.controller,
        onOpenSettings: _openSettings,
      ),
    );
  }
}
