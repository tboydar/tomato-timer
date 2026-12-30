import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // 透明視窗（最終方案）：Flutter 引擎 surface 是不透明的（引擎層限制），
    // 清透玻璃做不到；改用 macOS 通知中心式「白色薄玻璃」—
    // NSVisualEffectView .titlebar 材質 alpha 0.7：玻璃感明顯、
    // 背後內容隱約透出、深色文字清晰可讀。
    self.isOpaque = false
    self.backgroundColor = NSColor.clear

    let glass = NSVisualEffectView(frame: NSRect(origin: .zero, size: windowFrame.size))
    glass.material = .titlebar
    glass.blendingMode = .behindWindow
    glass.state = .followsWindowActiveState
    glass.wantsLayer = true
    glass.alphaValue = 0.7
    glass.autoresizingMask = [.width, .height]
    self.contentView?.addSubview(glass, positioned: .below, relativeTo: nil)

    // 全螢幕 app 也浮在上面：加入所有空間（Space）+ 全螢幕輔助視窗
    self.collectionBehavior.insert(.canJoinAllSpaces)
    self.collectionBehavior.insert(.fullScreenAuxiliary)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
