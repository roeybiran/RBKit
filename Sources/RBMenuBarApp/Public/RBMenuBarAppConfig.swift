import AppKit
import Foundation
import LicenseKit
import PermissionsKit
import RBKit
import SwiftUI

public struct RBMenuBarAppConfig<GeneralSettingsView: View, OnboardingCustomView: View> {

  // MARK: Lifecycle

  public init(
    permissions: [Permission],
    menuItems: [NSMenuItem],
    settingsPanes: [Pane],
    settingsWindowWidth: CGFloat = 480,
    onboardingWindowWidth: CGFloat = 480,
    websiteURL: URL,
    crashReportEmail: String,
    storeID: String,
    trialUsageLimit: Int = 10,
    analyticsAppID: String,
    debugMenuItems: [NSMenuItem],
    leadingGeneralSettingsView: GeneralSettingsView? = nil,
    onboardingCustomView: OnboardingCustomView,
    performMigrations: @escaping () -> Void,
  ) {
    self.permissions = permissions
    self.menuItems = menuItems
    self.settingsPanes = settingsPanes
    self.settingsWindowWidth = settingsWindowWidth
    self.onboardingWindowWidth = onboardingWindowWidth
    self.websiteURL = websiteURL
    self.crashReportEmail = crashReportEmail
    self.storeID = storeID
    self.trialUsageLimit = trialUsageLimit
    self.analyticsAppID = analyticsAppID
    self.debugMenuItems = debugMenuItems
    self.leadingGeneralSettingsView = leadingGeneralSettingsView
    self.onboardingCustomView = onboardingCustomView
    self.performMigrations = performMigrations
  }

  // MARK: Public

  public let permissions: [Permission]
  public let menuItems: [NSMenuItem]
  public let settingsPanes: [Pane]
  public let settingsWindowWidth: CGFloat
  public let onboardingWindowWidth: CGFloat
  /// The app's website, e.g. `https://example.com`. Help, purchase and licensing live under it.
  public let websiteURL: URL
  public let crashReportEmail: String
  public let storeID: String
  public let trialUsageLimit: Int
  public let analyticsAppID: String
  public let debugMenuItems: [NSMenuItem]
  public let leadingGeneralSettingsView: GeneralSettingsView?
  public let onboardingCustomView: OnboardingCustomView
  public let performMigrations: () -> Void

  /// `<website>/help`
  public var helpURL: URL {
    websiteURL.appending(path: String.HELP_PATH)
  }

  /// `<website>/purchase`
  public var purchaseURL: URL {
    websiteURL.appending(path: String.PURCHASE_PATH)
  }

  /// `<website>/license`, where license-worker answers `/activate`, `/check` and `/reset`.
  public var licenseServerURL: URL {
    websiteURL.appending(path: String.LICENSE_PATH)
  }
}
