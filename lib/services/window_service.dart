import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

/// 桌面視窗管理：把主視窗變成「釘在螢幕最上方、永遠置頂」的小橫條。
///
/// 行動裝置與 Web 沒有視窗系統，所有方法都是 no-op；
/// 平台通道出錯時靜默降級，不讓例外沿著每秒一次的呼叫炸開。
class WindowService {
  WindowService._();

  /// 是否為有視窗系統的桌面平台。
  static bool get isDesktop =>
      !kIsWeb &&
      (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

  /// 只有在 [init] 成功執行過後才允許呼叫 window_manager API，
  /// 避免在測試環境或非桌面平台碰到 MissingPluginException。
  static bool _ready = false;

  static Future<void> init() async {
    if (!isDesktop) return;
    try {
      await windowManager.ensureInitialized();
      await windowManager.waitUntilReadyToShow(
        const WindowOptions(
          size: Size(420, 60),
          minimumSize: Size(340, 52),
          alwaysOnTop: true,
          title: '蕃茄鐘 Tomato Timer',
          titleBarStyle: TitleBarStyle.hidden,
        ),
        () async {
          await windowManager.setAlwaysOnTop(true);
          await windowManager.setAlignment(Alignment.topCenter);
          await windowManager.setResizable(false);
          // 透明背景（macOS 已在 MainFlutterWindow.swift 關閉 opaque）
          try {
            await windowManager.setBackgroundColor(Colors.transparent);
          } catch (_) {}
          await windowManager.show();
        },
      );
      _ready = true;
    } catch (e) {
      // 初始化失敗就降級為一般視窗，app 功能照常
      debugPrint('視窗初始化失敗，降級為一般視窗：$e');
    }
  }

  /// 讓使用者可以拖曳整條視窗（橫條本身沒有標題列）。
  static Future<void> startDragging() async {
    if (!_ready) return;
    try {
      await windowManager.startDragging();
    } catch (_) {}
  }

  /// 同步倒數到視窗標題（工作列 / Command-Tab 也看得到）。
  static Future<void> setTitle(String title) async {
    if (!_ready) return;
    try {
      await windowManager.setTitle(title);
    } catch (_) {}
  }

  /// 切換設定面板時改變視窗高度。
  static Future<void> setSize(Size size) async {
    if (!_ready) return;
    try {
      await windowManager.setSize(size);
    } catch (_) {}
  }
}
