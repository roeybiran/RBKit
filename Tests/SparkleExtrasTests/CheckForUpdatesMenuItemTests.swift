import AppKit
import Testing
@testable import SparkleExtras

@MainActor
struct CheckForUpdatesMenuItemTests {
  @Test
  func `init() configures default title, action, target, and keyEquivalent`() {
    let target = NSObject()
    let action = #selector(NSObject.description)
    let sut = NSMenuItem.CheckForUpdates(action: action, target: target)

    #expect(sut.title == .defaultMenuItemTitle)
    #expect(sut.action == action)
    #expect(sut.target as? NSObject === target)
    #expect(sut.keyEquivalent.isEmpty)
  }

  @Test
  func `menuItemTitle reflects update availability`() {
    #expect(UpdateState.idle.menuItemTitle == .defaultMenuItemTitle)
    #expect(UpdateState.checking.menuItemTitle == .defaultMenuItemTitle)
    #expect(UpdateState.available(UpdateInfo(version: "2.0.0")).menuItemTitle == "Update Available (2.0.0)…")
    #expect(UpdateState.readyToInstall(UpdateInfo(version: "2.0.0")).menuItemTitle == "Install Update (2.0.0)…")
    #expect(UpdateState.readyToInstall(UpdateInfo(version: "")).menuItemTitle == "Install Update & Relaunch…")
  }
}
