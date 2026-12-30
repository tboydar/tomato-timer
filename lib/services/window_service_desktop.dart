import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:macos_window_utils/macos_window_utils.dart';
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

  /// 原生玻璃層強度（設定滑桿即時控制）。
  static double _glassStrength = 0.4;

  /// 原生玻璃 subview 的 ID（addVisualEffectSubview 回傳）。
  static int? _glassSubviewId;

  static Future<void> init({double glassStrength = 0.4}) async {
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
          // setAsFrameless 模式下標題列由系統繪製，留空避免與 app 內容重複
          title: '',
          titleBarStyle: TitleBarStyle.hidden,
        ),
        () async {
          await windowManager.setAlwaysOnTop(true);
          await windowManager.setAlignment(Alignment.topCenter);
          await windowManager.setResizable(false);
          // setAsFrameless 之後再補一次隱藏標題列，避免系統標題文字
          // 在透明視窗上重複顯示倒數資訊
          await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
          // 透明背景（macOS 已在 MainFlutterWindow.swift 關閉 opaque）
          try {
            await windowManager.setBackgroundColor(Colors.transparent);
          } catch (_) {}
          await windowManager.show();
        },
      );
      // macos_window_utils：把 FlutterView 的 layer 設成透明，
      // 解決 Flutter 引擎 surface 不透明的問題（window_manager 做不到這層）
      try {
        await WindowManipulator.initialize();
        await WindowManipulator.setWindowBackgroundColorToClear();
        // 原生玻璃 subview：frame 開得比視窗大（y 從底部起算），
        // 任何視窗尺寸都完全覆蓋，免處理 resize。強度由滑桿即時控制。
        _glassStrength = glassStrength.clamp(0.0, 1.0);
        _glassSubviewId = await WindowManipulator.addVisualEffectSubview(
          VisualEffectSubviewProperties(
            frameX: 0,
            frameY: 0,
            frameWidth: 420,
            frameHeight: 2000,
            alphaValue: _glassStrength,
            cornerRadius: 14,
            material: NSVisualEffectViewMaterial.hudWindow,
            state: NSVisualEffectViewState.active,
          ),
        );
      } catch (e) {
        debugPrint('macos_window_utils 透明化失敗：$e');
      }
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

  /// 設定滑桿即時調整原生玻璃強度（0 = 全透，完全沒有霧面）。
  static Future<void> setGlassStrength(double strength) async {
    _glassStrength = strength.clamp(0.0, 1.0);
    final id = _glassSubviewId;
    if (!_ready || id == null) return;
    try {
      await WindowManipulator.updateVisualEffectSubviewProperties(
        id,
        VisualEffectSubviewProperties(alphaValue: _glassStrength),
      );
    } catch (_) {}
  }
}
