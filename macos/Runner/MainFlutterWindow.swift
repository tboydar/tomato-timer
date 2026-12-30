import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // 透明視窗背景：讓置頂橫條不擋住底下的畫面
    self.isOpaque = false
    self.backgroundColor = NSColor.clear
    flutterViewController.view.layer?.isOpaque = false

    // 毛玻璃（vibrancy）：底下的桌面會模糊透出來，
    // 跟 macOS 選單列 app 一樣的質感，透明感看得到、文字也清晰
    let visualEffectView = NSVisualEffectView(frame: NSRect(origin: .zero, size: windowFrame.size))
    visualEffectView.material = .underWindowBackground
    visualEffectView.blendingMode = .behindWindow
    visualEffectView.state = .active
    visualEffectView.wantsLayer = true
    visualEffectView.autoresizingMask = [.width, .height]
    self.contentView?.addSubview(visualEffectView, positioned: .below, relativeTo: nil)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
