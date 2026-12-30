/// 桌面視窗管理：把主視窗變成「釘在螢幕最上方、永遠置頂」的小橫條。
///
/// 行動裝置與 Web 沒有視窗系統，所有方法都是 no-op；
/// 平台通道出錯時靜默降級，不讓例外沿著每秒一次的呼叫炸開。
///
/// 實作依平台拆開：桌面版用到 `dart:io` 與 window_manager（web target
/// 沒有 dart:io，直接 import 會讓 `flutter build web` 編譯失敗），
/// 因此這裡只做條件載入，Web 走 [WindowService] 的 no-op stub。
library;

export 'window_service_stub.dart'
    if (dart.library.io) 'window_service_desktop.dart';
