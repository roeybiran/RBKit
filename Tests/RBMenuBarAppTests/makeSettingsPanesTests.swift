import AppKit
import SwiftUI
import Testing
@testable import RBMenuBarApp

@MainActor
@Suite(
  .disabled(
    "Disabled because makeSettingsPanes eagerly constructs UpdatesSettingsView, which starts the real Sparkle updater and can block the suite with a modal alert."
  )
)
struct MakeSettingsPanesTests {
  @Test
  func `makeSettingsPanes, without storeID, should omit License pane`() {
    let panes = makeSettingsPanes(
      statusItem: NSStatusItem(),
      permissions: [],
      leadingGeneralSettingsView: nil as EmptyView?,
      analyticsAppID: nil,
      storeID: nil,
      purchaseURL: URL(filePath: "/tmp/purchase"),
      extraPanes: [],
    )

    #expect(panes.map(\.identifier) == ["general"])
  }

  @Test
  func `makeSettingsPanes, with storeID, should include General and License panes`() {
    let panes = makeSettingsPanes(
      statusItem: NSStatusItem(),
      permissions: [],
      leadingGeneralSettingsView: Text("Prelude"),
      analyticsAppID: "telemetry-app",
      storeID: "store",
      purchaseURL: URL(filePath: "/tmp/purchase"),
      extraPanes: [],
    )

    #expect(panes.map(\.identifier) == ["general", "license"])
  }
}
