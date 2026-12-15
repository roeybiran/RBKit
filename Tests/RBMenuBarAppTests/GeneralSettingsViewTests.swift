import AppKit
import SwiftUI
import Testing
@testable import RBMenuBarApp

@MainActor
struct GeneralSettingsViewTests {
  @Test
  func `init, without leadingGeneralSettingsView or analyticsAppID, should set both to nil`() {
    let view = GeneralSettingsView<EmptyView>(
      statusItem: NSStatusItem(),
      permissions: [],
      showsPreferredScreenSetting: false,
      showsInputSourceSetting: false,
      analyticsAppID: nil,
      leadingGeneralSettingsView: nil,
    )

    #expect(view.leadingGeneralSettingsView == nil)
    #expect(view.analyticsAppID == nil)
    #expect(view.showsPreferredScreenSetting == false)
    #expect(view.showsInputSourceSetting == false)
  }

  @Test
  func `init, with leadingGeneralSettingsView and optional flags, should set them`() {
    let view = GeneralSettingsView(
      statusItem: NSStatusItem(),
      permissions: [],
      showsPreferredScreenSetting: true,
      showsInputSourceSetting: true,
      analyticsAppID: "telemetry-app",
      leadingGeneralSettingsView: Text("Prelude"),
    )

    #expect(view.leadingGeneralSettingsView != nil)
    #expect(view.analyticsAppID == "telemetry-app")
    #expect(view.showsPreferredScreenSetting == true)
    #expect(view.showsInputSourceSetting == true)
  }
}
