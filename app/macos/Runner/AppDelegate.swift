import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  /// Where the novra:// links the system opens the app with go to the app
  /// (channel novra/desktop, method link); those that come before the app
  /// asks for them (method pending) wait.
  private var channel: FlutterMethodChannel?
  private var pending: [String] = []
  private var listening = false

  override func applicationDidFinishLaunching(_ notification: Notification) {
    if let controller = mainFlutterWindow?.contentViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(name: "novra/desktop", binaryMessenger: controller.engine.binaryMessenger)
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        if call.method == "pending" {
          self.listening = true
          result(self.pending)
          self.pending = []
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      self.channel = channel
    }
    super.applicationDidFinishLaunching(notification)
  }

  override func application(_ application: NSApplication, open urls: [URL]) {
    for url in urls where url.scheme == "novra" {
      if listening, let channel = channel {
        channel.invokeMethod("link", arguments: url.absoluteString)
      } else {
        pending.append(url.absoluteString)
      }
    }
    mainFlutterWindow?.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
