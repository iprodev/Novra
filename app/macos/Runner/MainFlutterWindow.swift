import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    // A phone-shaped window, as the app is laid out for one.
    var windowFrame = self.frame
    windowFrame.size = NSSize(width: 440, height: 780)
    self.setFrame(windowFrame, display: true)
    self.center()
    self.minSize = NSSize(width: 360, height: 560)
    self.title = "Novra"

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
