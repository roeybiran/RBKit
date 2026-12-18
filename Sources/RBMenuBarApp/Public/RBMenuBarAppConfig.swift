import AppKit
import Foundation
import LicenseKit
import PermissionsKit
import RBKit
import SwiftUI

public struct RBMenuBarAppConfig<GeneralSettingsView: View, OnboardingCustomView: View> {

  // MARK: Lifecycle

  public init(
    statusItemImage: StatusItemImage = .named("StatusItem"),
    permissions: [Permission] = [],
    menuItems: [NSMenuItem] = [],
    debugMenuItems: [NSMenuItem] = [],
    settingsPanes: [Pane] = [],
    settingsWindowWidth: CGFloat = 480,
    websiteURL: URL,
    helpURL: URL? = nil,
    acknowledgements: [Acknowledgement] = [],
    crashReportEmail: String? = nil,
    licensing: Licensing? = nil,
    analyticsAppID: String? = nil,
    onboarding: Onboarding? = nil,
    leadingGeneralSettingsView: GeneralSettingsView? = nil,
    showsPreferredScreenSetting: Bool = false,
    showsInputSourceSetting: Bool = false,
    performMigrations: @escaping () -> Void = { },
  ) {
    self.statusItemImage = statusItemImage
    self.permissions = permissions
    self.menuItems = menuItems
    self.debugMenuItems = debugMenuItems
    self.settingsPanes = settingsPanes
    self.settingsWindowWidth = settingsWindowWidth
    self.websiteURL = websiteURL
    _helpURL = helpURL
    self.acknowledgements = acknowledgements
    self.crashReportEmail = crashReportEmail
    self.licensing = licensing
    self.analyticsAppID = analyticsAppID
    self.onboarding = onboarding
    self.leadingGeneralSettingsView = leadingGeneralSettingsView
    self.showsPreferredScreenSetting = showsPreferredScreenSetting
    self.showsInputSourceSetting = showsInputSourceSetting
    self.performMigrations = performMigrations
  }

  // MARK: Public

  public enum StatusItemImage: Sendable, Equatable {
    case named(String)
    case systemSymbol(String, accessibilityDescription: String? = nil)
  }

  public struct Licensing: Sendable, Equatable {

    // MARK: Lifecycle

    public init(storeID: String, trialUsageLimit: Int = 10) {
      self.storeID = storeID
      self.trialUsageLimit = trialUsageLimit
    }

    // MARK: Public

    public let storeID: String
    public let trialUsageLimit: Int
  }

  public struct Onboarding {

    // MARK: Lifecycle

    public init(windowWidth: CGFloat = 480, customView: OnboardingCustomView) {
      self.windowWidth = windowWidth
      self.customView = customView
    }

    public init(windowWidth: CGFloat = 480) where OnboardingCustomView == EmptyView {
      self.windowWidth = windowWidth
      customView = EmptyView()
    }

    // MARK: Public

    public let windowWidth: CGFloat
    public let customView: OnboardingCustomView
  }

  /// The status bar icon. Defaults to `.named("StatusItem")`.
  public let statusItemImage: StatusItemImage
  public let permissions: [Permission]
  public let menuItems: [NSMenuItem]
  public let debugMenuItems: [NSMenuItem]
  public let settingsPanes: [Pane]
  public let settingsWindowWidth: CGFloat
  /// The app's website, e.g. `https://example.com` or a GitHub repository URL.
  public let websiteURL: URL
  public let acknowledgements: [Acknowledgement]
  public let crashReportEmail: String?
  public let licensing: Licensing?
  public let analyticsAppID: String?
  public let onboarding: Onboarding?
  public let leadingGeneralSettingsView: GeneralSettingsView?
  public let showsPreferredScreenSetting: Bool
  public let showsInputSourceSetting: Bool
  public let performMigrations: () -> Void

  /// Custom help URL if provided, otherwise `<website>/help`.
  public var helpURL: URL {
    _helpURL ?? websiteURL.appending(path: String.HELP_PATH)
  }

  /// `<website>/purchase`
  public var purchaseURL: URL {
    websiteURL.appending(path: String.PURCHASE_PATH)
  }

  /// `<website>/license`, where license-worker answers `/activate`, `/check` and `/reset`.
  public var licenseServerURL: URL {
    websiteURL.appending(path: String.LICENSE_PATH)
  }

  // MARK: Private

  private let _helpURL: URL?
}
