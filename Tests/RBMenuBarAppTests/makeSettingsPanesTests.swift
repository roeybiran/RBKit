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
  func `makeSettingsPanes, without leadingGeneralSettingsView, should include General pane first`() {
    let panes = makeSettingsPanes(
      statusItem: NSStatusItem(),
      permissions: [],
      leadingGeneralSettingsView: nil as EmptyView?,
      analyticsAppID: "telemetry-app",
      storeID: "store",
      purchaseURL: URL(filePath: "/tmp/purchase"),
      extraPanes: [],
    )

    #expect(panes.first?.identifier == "general")
  }

  @Test
  func `makeSettingsPanes, with leadingGeneralSettingsView, should build General pane`() throws {
    let panes = makeSettingsPanes(
      statusItem: NSStatusItem(),
      permissions: [],
      leadingGeneralSettingsView: Text("Prelude"),
      analyticsAppID: "telemetry-app",
      storeID: "store",
      purchaseURL: URL(filePath: "/tmp/purchase"),
      extraPanes: [],
    )

    let generalPane = try #require(panes.first)
    #expect(generalPane.identifier == "general")
  }
}
