import AppKit
import SwiftUI
import Testing
@testable import RBMenuBarApp

@MainActor
struct GeneralSettingsViewTests {
  @Test
  func `init, without leadingGeneralSettingsView, should set it to nil`() {
    let view = GeneralSettingsView<EmptyView>(
      statusItem: NSStatusItem(),
      permissions: [],
      analyticsAppID: "telemetry-app",
      leadingGeneralSettingsView: nil,
    )

    #expect(view.leadingGeneralSettingsView == nil)
  }

  @Test
  func `init, with leadingGeneralSettingsView, should set it`() {
    let view = GeneralSettingsView(
      statusItem: NSStatusItem(),
      permissions: [],
      analyticsAppID: "telemetry-app",
      leadingGeneralSettingsView: Text("Prelude"),
    )

    #expect(view.leadingGeneralSettingsView != nil)
  }
}
