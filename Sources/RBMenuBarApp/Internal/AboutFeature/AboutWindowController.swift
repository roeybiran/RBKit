import AppKit
import SwiftUI

// MARK: - AboutWindowController

final class AboutWindowController: NSWindowController {

  convenience init() {
    // let contentViewController = NSHostingView(rootView: AboutView())

    let window = NSWindow(
      contentRect: .zero,
      styleMask: [.titled, .closable, .fullSizeContentView],
      backing: .buffered,
      defer: false,
    )
    window.contentView = NSView()
    window.title = "About \(String.appName)"
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.toolbarStyle = .unified
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    window.animationBehavior = .utilityWindow
    window.backgroundColor = .clear
    window.center()
    window.standardWindowButton(.miniaturizeButton)?.isHidden = true
    window.standardWindowButton(.zoomButton)?.isHidden = true

    self.init(window: window)

    shouldCascadeWindows = false
  }

  // MARK: Lifecycle
}
