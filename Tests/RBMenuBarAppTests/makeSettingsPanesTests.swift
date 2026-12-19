import AppKit
import Dependencies
import SwiftUI
import Testing
@testable import RBMenuBarApp

@MainActor
struct MakeSettingsPanesTests {
  @Test
  func `makeSettingsPanes, without storeID, should omit License pane`() {
    let panes = withDependencies {
      $0.sparkleClient.state = { .idle }
      $0.sparkleClient.lastUpdateCheckDate = { nil }
    } operation: {
      makeSettingsPanes(
        statusItem: NSStatusItem(),
        permissions: [],
        leadingGeneralSettingsView: nil as EmptyView?,
        analyticsAppID: nil,
        storeID: nil,
        purchaseURL: URL(filePath: "/tmp/purchase"),
        extraPanes: [],
      )
    }

    #expect(panes.map(\.identifier) == ["general"])
  }

  @Test
  func `makeSettingsPanes, with storeID, should include General and License panes`() {
    let panes = withDependencies {
      $0.sparkleClient.state = { .idle }
      $0.sparkleClient.lastUpdateCheckDate = { nil }
    } operation: {
      makeSettingsPanes(
        statusItem: NSStatusItem(),
        permissions: [],
        leadingGeneralSettingsView: Text("Prelude"),
        analyticsAppID: "telemetry-app",
        storeID: "store",
        purchaseURL: URL(filePath: "/tmp/purchase"),
        extraPanes: [],
      )
    }

    #expect(panes.map(\.identifier) == ["general", "license"])
  }
}
