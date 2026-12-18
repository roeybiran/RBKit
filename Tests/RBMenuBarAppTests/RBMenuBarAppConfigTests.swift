import SwiftUI
import Testing
@testable import RBMenuBarApp

struct RBMenuBarAppConfigTests {
  @Test
  func `init, with minimal arguments, should use sensible defaults and derive website URLs`() throws {
    let config = RBMenuBarAppConfig<EmptyView, EmptyView>(
      websiteURL: try #require(URL(string: "https://example.com"))
    )

    #expect(config.statusItemImage == .named("StatusItem"))
    #expect(config.permissions.isEmpty)
    #expect(config.menuItems.isEmpty)
    #expect(config.debugMenuItems.isEmpty)
    #expect(config.settingsPanes.isEmpty)
    #expect(config.settingsWindowWidth == 480)
    #expect(config.helpURL.absoluteString == "https://example.com/help")
    #expect(config.purchaseURL.absoluteString == "https://example.com/purchase")
    #expect(config.licenseServerURL.absoluteString == "https://example.com/license")
    #expect(config.acknowledgements.isEmpty)
    #expect(config.crashReportEmail == nil)
    #expect(config.licensing == nil)
    #expect(config.analyticsAppID == nil)
    #expect(config.onboarding == nil)
    #expect(config.leadingGeneralSettingsView == nil)
    #expect(config.showsPreferredScreenSetting == false)
    #expect(config.showsInputSourceSetting == false)
  }

  @Test
  func `init, with custom helpURL, should use it instead of appending help path`() throws {
    let repoURL = try #require(URL(string: "https://github.com/roeybiran/knobby"))
    let config = RBMenuBarAppConfig<EmptyView, EmptyView>(
      websiteURL: repoURL,
      helpURL: repoURL,
    )

    #expect(config.helpURL == repoURL)
  }

  @Test
  func `init, with explicit commercial options and views, should store all values`() throws {
    let acknowledgements = [
      Acknowledgement(name: "Sparkle", url: try #require(URL(string: "https://github.com/sparkle-project/Sparkle"))),
      Acknowledgement(
        name: "The Composable Architecture",
        url: try #require(URL(string: "https://github.com/pointfreeco/swift-composable-architecture")),
      ),
    ]
    let config = RBMenuBarAppConfig(
      settingsWindowWidth: 640,
      websiteURL: try #require(URL(string: "https://example.com")),
      acknowledgements: acknowledgements,
      crashReportEmail: "help@example.com",
      licensing: RBMenuBarAppConfig.Licensing(storeID: "store", trialUsageLimit: 5),
      analyticsAppID: "telemetry-app",
      onboarding: RBMenuBarAppConfig.Onboarding(windowWidth: 720, customView: Text("Custom onboarding")),
      leadingGeneralSettingsView: Text("Prelude"),
      showsPreferredScreenSetting: true,
      showsInputSourceSetting: true,
    )

    #expect(config.settingsWindowWidth == 640)
    #expect(config.acknowledgements == acknowledgements)
    #expect(config.crashReportEmail == "help@example.com")
    #expect(config.licensing == RBMenuBarAppConfig.Licensing(storeID: "store", trialUsageLimit: 5))
    #expect(config.analyticsAppID == "telemetry-app")
    #expect(config.onboarding?.windowWidth == 720)
    #expect(config.onboarding?.customView == Text("Custom onboarding"))
    #expect(config.leadingGeneralSettingsView != nil)
    #expect(config.showsPreferredScreenSetting == true)
    #expect(config.showsInputSourceSetting == true)
  }
}
