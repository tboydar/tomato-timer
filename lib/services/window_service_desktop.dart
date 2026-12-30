import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

/// 桌面平台的視窗管理實作（由 window_service.dart 條件載入，
/// API 必須與 window_service_stub.dart 保持一致）。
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
      // 透明視窗的官方配方：frameless + clear backing，
      // Flutter 引擎的 surface 才會跟著透明（isOpaque=false 不夠）。
      await windowManager.setAsFrameless();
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
      // waitUntilReadyToShow 可能已建立視窗但仍處於隱藏狀態；
      // _ready 仍為 false 會讓後續方法全部 early-return，沒有其他補救
      // 路徑，所以這裡盡量把它顯示出來，避免 app 整個隱形。
      try {
        await windowManager.show();
      } catch (_) {}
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
