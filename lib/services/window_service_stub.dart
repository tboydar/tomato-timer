import 'dart:ui' show Size;

/// Web／無 `dart:io` 平台的 no-op 實作。
///
/// 由 window_service.dart 條件載入；API 必須與
/// window_service_desktop.dart 的 [WindowService] 保持一致。
class WindowService {
  WindowService._();

  /// 是否為有視窗系統的桌面平台（Web 永遠否）。
  static bool get isDesktop => false;

  static Future<void> init({double glassStrength = 0.4}) async {}

  /// 讓使用者可以拖曳整條視窗（橫條本身沒有標題列）。
  static Future<void> startDragging() async {}

  /// 同步倒數到視窗標題（工作列 / Command-Tab 也看得到）。
  static Future<void> setTitle(String title) async {}

  /// 切換設定面板時改變視窗高度。
  static Future<void> setSize(Size size) async {}

  /// 設定滑桿即時調整原生玻璃強度（Web 無作用）。
  static Future<void> setGlassStrength(double strength) async {}
}
