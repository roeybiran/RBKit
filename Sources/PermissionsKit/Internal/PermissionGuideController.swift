import AppKit
import SwiftUI

// MARK: - PermissionGuideController

@MainActor
final class PermissionGuideController {

  // MARK: Internal

  static let shared = PermissionGuideController()

  static func configure(
    permission: Permission,
    appName: String,
    onGoBack: @escaping @Sendable @MainActor () -> Void,
  ) -> CGSize {
    shared.configure(permission: permission, appName: appName, onGoBack: onGoBack)
  }

  static func show(at origin: CGPoint) {
    shared.show(at: origin)
  }

  static func hide() {
    shared.hide()
  }

  func configure(
    permission: Permission,
    appName: String,
    onGoBack: @escaping @Sendable @MainActor () -> Void,
  ) -> CGSize {
    let rootView = PermissionGuideView(
      permission: permission,
      appName: appName,
      onGoBack: onGoBack,
    )

    let panel = panel ?? makePanel()
    self.panel = panel

    let hostingView = NSHostingView(rootView: rootView)
    hostingView.layoutSubtreeIfNeeded()
    panel.contentView = hostingView
    let size = hostingView.fittingSize
    panel.setContentSize(size)
    return size
  }

  func show(at origin: CGPoint) {
    guard let panel else { return }
    if panel.frame.origin != origin {
      panel.setFrameOrigin(origin)
    }
    if !panel.isVisible {
      panel.orderFrontRegardless()
    }
  }

  func hide() {
    panel?.orderOut(nil)
  }

  // MARK: Private

  private var panel: NSPanel?

  private func makePanel() -> NSPanel {
    let panel = NSPanel(
      contentRect: .zero,
      styleMask: [.nonactivatingPanel, .borderless],
      backing: .buffered,
      defer: false,
    )
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.hidesOnDeactivate = false
    panel.worksWhenModal = true
    panel.isMovableByWindowBackground = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    return panel
  }
}
