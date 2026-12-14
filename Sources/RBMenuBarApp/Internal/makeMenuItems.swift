import AppKit
import Foundation
import LicenseKit
import RBKit
import SparkleExtras
import SwiftUI

@MainActor
func makeMenuItems(
  settingsSelector: Selector = #selector(
    RBMenuBarAppDelegate<EmptyView, EmptyView>.orderFrontSettingsWindow(_:)
  ),
  target: AnyObject? = nil,
) -> [NSMenuItem] {
  let settingsMenuItem = NSMenuItem.settings(action: settingsSelector, target: target)

  let checkForUpdatesMenuItem = NSMenuItem.CheckForUpdates()
  checkForUpdatesMenuItem.image = NSImage(systemSymbolName: "square.and.arrow.down", accessibilityDescription: nil)

  let toggleSettingsWindowFloatsMenuItem = NSMenuItem.ToggleSettingsWindowFloats()
  toggleSettingsWindowFloatsMenuItem.image = NSImage(systemSymbolName: "rectangle.stack", accessibilityDescription: nil)

  let helpMenuItem = NSMenuItem.help(
    selector: #selector(RBMenuBarAppDelegate<EmptyView, EmptyView>.openOnlineHelp(_:)),
    target: target,
  )

  return [
    NSMenuItem.about(target: target),
    NSMenuItem.separator(),
    settingsMenuItem,
    checkForUpdatesMenuItem,
    NSMenuItem.separator(),
    toggleSettingsWindowFloatsMenuItem,
    NSMenuItem.separator(),
    helpMenuItem,
    NSMenuItem.separator(),
    NSMenuItem.quit,
  ]
}
