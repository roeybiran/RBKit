import AppKit
import Dependencies
import LicenseKit
import OnboardingKit
import RBAnalytics
import RBKit
import SparkleExtras
import SwiftUI

// MARK: - RBMenuBarAppDelegate

@MainActor
open class RBMenuBarAppDelegate<GeneralSettingsView: View, OnboardingCustomView: View>: NSObject, NSApplicationDelegate {

  // MARK: Open

  open func makeRBMenuBarAppConfig() -> RBMenuBarAppConfig<GeneralSettingsView, OnboardingCustomView> {
    fatalError("Subclasses must provide a config.")
  }

  /// If you override this in a subclass, call `super.applicationDidFinishLaunching(_:)` first.
  /// `NSObject` does not implement this delegate callback, so this base implementation is the root.
  open func applicationDidFinishLaunching(_: Notification) {
    let app = NSApplication.shared
    assert(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
    assert(Bundle.main.object(forInfoDictionaryKey: "SUEnableAutomaticChecks") as? Bool == true)
    assert(!(Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String ?? "").isEmpty)
    assert(!(Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? "").isEmpty)
    assert(Bundle.main.url(forResource: "MainMenu", withExtension: "xib") == nil)

    let config = makeRBMenuBarAppConfig()
    helpURL = config.helpURL

    // MARK: - Migrations

    migrateAnalytics()
    // Hosting app migrations run after our built-in migrations.
    config.performMigrations()

    // MARK: - Menu Bar

    let settingsSelector = #selector(orderFrontSettingsWindow(_:))
    app.mainMenu = .menuBar {
      NSMenuItem.applicationMenu(settingsAction: settingsSelector, settingsTarget: self)
      NSMenuItem.fileMenu
      NSMenuItem.editMenu
      NSMenuItem.windowMenu()
      NSMenuItem.helpMenu()
    }

    let dropdown = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    dropdown.image = NSImage(systemSymbolName: "ellipsis.circle", accessibilityDescription: nil)
    dropdown.isHidden = true
    var menuItems = config.menuItems
    if !menuItems.isEmpty {
      menuItems.append(.separator())
    }
    menuItems.append(contentsOf: makeMenuItems(settingsSelector: settingsSelector, target: self))
    menuItems.append(contentsOf: config.debugMenuItems)

    let generalMenu = NSMenu(String.appName) {
      dropdown
      menuItems
    }

    // MARK: - License

    Task {
      await licenseManagerClient.start(
        productID: config.storeID,
        serverURL: config.licenseServerURL,
        usageLimit: config.trialUsageLimit,
      )
      await migrateLegacyLicense(productID: config.storeID)
    }

    // MARK: - Crash Reports

    CrashReporterWindow.showModalIfNeeded(email: config.crashReportEmail)

    // MARK: - Sparkle

    // WIP

    // MARK: - Analytics

    analyticsServiceClient.start(config.analyticsAppID)

    // MARK: - Status Item

    statusItem.button?.image = NSImage(named: "StatusItem")
    statusItem.button?.image?.isTemplate = true
    statusItem.button?.target = statusItem
    #if DEBUG
    statusItem.button?.title = "DEV"
    #elseif PROFILE
    statusItem.button?.title = "PRF"
    #endif

    // MARK: - General Menu

    generalMenuButton.menu = generalMenu
    statusItem.menu = generalMenu

    // MARK: - Onboarding

    NSApplication.shared.setActivationPolicy(.regular)
    _ = OnboardingController.onboardIfNeeded(
      permissions: config.permissions,
      statusItem: statusItem,
      analyticsAppID: config.analyticsAppID,
      onboardingWindowWidth: config.onboardingWindowWidth,
      customView: config.onboardingCustomView,
    )
    NSApplication.shared.setActivationPolicy(.accessory)

    // MARK: - Settings

    let settingsPanes = makeSettingsPanes(
      statusItem: statusItem,
      permissions: config.permissions,
      leadingGeneralSettingsView: config.leadingGeneralSettingsView,
      analyticsAppID: config.analyticsAppID,
      storeID: config.storeID,
      purchaseURL: config.purchaseURL,
      extraPanes: config.settingsPanes,
    )
    settingsWindowController.setPanes(settingsPanes)
  }

  open func applicationSupportsSecureRestorableState(_: NSApplication) -> Bool {
    true
  }

  @objc
  open func orderFrontStandardAboutPanel(_ sender: Any?) {
    NSApp.activate(ignoringOtherApps: true)
    NSApplication.shared.orderFrontStandardAboutPanel(sender)
  }

  @objc
  open func orderFrontSettingsWindow(_ sender: Any?) {
    settingsWindowController.window?.makeKeyAndOrderFront(sender)
    settingsWindowController.window?.orderFrontRegardless()
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  @objc
  open func showLicensePane(_ sender: Any?) {
    orderFrontSettingsWindow(sender)
    settingsWindowController.openPane(identifier: "license")
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  @objc
  open func openOnlineHelp(_: Any?) {
    guard let helpURL else { return }
    NSWorkspace.shared.open(helpURL)
  }

  // MARK: Public

  public let generalMenuButton = GeneralMenuButton()
  public let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  public let settingsWindowController = SettingsWindowController()

  // MARK: Private

  @Dependency(\.analyticsServiceClient) private var analyticsServiceClient
  @Dependency(\.licenseManagerClient) private var licenseManagerClient

  private var helpURL: URL?
}
