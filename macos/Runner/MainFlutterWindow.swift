import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // 透明視窗：Dart 端 windowManager.setAsFrameless() +
    // macos_window_utils.setWindowBackgroundColorToClear() 讓引擎 surface 透明；
    // 玻璃霧面由原生 subview 負責，強度由設定滑桿即時控制（0% = 全透）。
    self.isOpaque = false
    self.backgroundColor = NSColor.clear

    // 全螢幕 app 也浮在上面：加入所有空間（Space）+ 全螢幕輔助視窗
    self.collectionBehavior.insert(.canJoinAllSpaces)
    self.collectionBehavior.insert(.fullScreenAuxiliary)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
