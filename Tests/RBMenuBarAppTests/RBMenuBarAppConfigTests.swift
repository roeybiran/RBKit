import SwiftUI
import Testing
@testable import RBMenuBarApp

struct RBMenuBarAppConfigTests {
  @Test
  func `init, without explicit window widths, should default both to 480, set leadingGeneralSettingsView to nil, and derive the website URLs`(
  ) throws {
    let config = RBMenuBarAppConfig<EmptyView, EmptyView>(
      permissions: [],
      menuItems: [],
      settingsPanes: [],
      websiteURL: try #require(URL(string: "https://example.com")),
      crashReportEmail: "help@example.com",
      storeID: "store",
      analyticsAppID: "telemetry-app",
      debugMenuItems: [],
      onboardingCustomView: EmptyView(),
      performMigrations: { },
    )

    #expect(config.helpURL.absoluteString == "https://example.com/help")
    #expect(config.purchaseURL.absoluteString == "https://example.com/purchase")
    #expect(config.licenseServerURL.absoluteString == "https://example.com/license")
    #expect(config.settingsWindowWidth == 480)
    #expect(config.onboardingWindowWidth == 480)
    #expect(config.leadingGeneralSettingsView == nil)
  }

  @Test
  func `init, with explicit window widths and leadingGeneralSettingsView, should set all three`() throws {
    let config = RBMenuBarAppConfig(
      permissions: [],
      menuItems: [],
      settingsPanes: [],
      settingsWindowWidth: 640,
      onboardingWindowWidth: 720,
      websiteURL: try #require(URL(string: "https://example.com")),
      crashReportEmail: "help@example.com",
      storeID: "store",
      analyticsAppID: "telemetry-app",
      debugMenuItems: [],
      leadingGeneralSettingsView: Text("Prelude"),
      onboardingCustomView: Text("Custom onboarding"),
      performMigrations: { },
    )

    #expect(config.settingsWindowWidth == 640)
    #expect(config.onboardingWindowWidth == 720)
    #expect(config.leadingGeneralSettingsView != nil)
    #expect(config.onboardingCustomView == Text("Custom onboarding"))
  }
}
