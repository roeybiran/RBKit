import AppKit
import SwiftUI
import Testing
@testable import RBMenuBarApp

// MARK: - makeMenuItemsTests

@MainActor
struct makeMenuItemsTests {
  @Test
  func `makeMenuItems, should build standard menu order`() {
    let checkForUpdatesMenuItem = NSMenuItem(title: "Check for Updates", action: nil, keyEquivalent: "")
    let items = makeMenuItems(checkForUpdatesMenuItem: checkForUpdatesMenuItem)

    #expect(items.count == 10)
    #expect(items[0].title.hasPrefix("About "))
    #expect(items[1].isSeparatorItem)
    #expect(items[2].action == #selector(RBMenuBarAppDelegate<EmptyView, EmptyView>.orderFrontSettingsWindow(_:)))
    #expect(items[3] === checkForUpdatesMenuItem)
    #expect(items[4].isSeparatorItem)
    #expect(items[5].isSeparatorItem == false)
    #expect(items[6].isSeparatorItem)
    #expect(items[7].action == #selector(RBMenuBarAppDelegate<EmptyView, EmptyView>.openOnlineHelp(_:)))
    #expect(items[8].isSeparatorItem)
    #expect(items[9].action == #selector(NSApplication.terminate))
    #expect(items[9].keyEquivalent == "q")
  }

  @Test
  func `makeMenuItems, with target, should wire delegate actions`() {
    let target = TestAppDelegate()
    let checkForUpdatesMenuItem = NSMenuItem(title: "Check for Updates", action: nil, keyEquivalent: "")
    let items = makeMenuItems(checkForUpdatesMenuItem: checkForUpdatesMenuItem, target: target)

    #expect(items[0].action == #selector(RBMenuBarAppDelegate<EmptyView, EmptyView>.orderFrontStandardAboutPanel(_:)))
    #expect(items[0].target as? TestAppDelegate === target)
    #expect(items[2].target as? TestAppDelegate === target)
    #expect(items[3] === checkForUpdatesMenuItem)
    #expect(items[7].target as? TestAppDelegate === target)
  }
}

// MARK: - TestAppDelegate

private final class TestAppDelegate: RBMenuBarAppDelegate<EmptyView, EmptyView> {
  override func makeRBMenuBarAppConfig() -> RBMenuBarAppConfig<EmptyView, EmptyView> {
    fatalError("Not used in menu tests")
  }
}
