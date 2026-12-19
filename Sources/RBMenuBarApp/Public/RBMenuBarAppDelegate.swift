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
    assert(Bundle.main.object(forInfoDictionaryKey: "SUAutomaticallyUpdate") as? Bool == true)
    assert(!(Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String ?? "").isEmpty)
    assert(!(Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String ?? "").isEmpty)
    assert(Bundle.main.url(forResource: "MainMenu", withExtension: "xib") == nil)
    assert(Bundle.main.url(forResource: "Credits", withExtension: "rtf") == nil)
    assert(Bundle.main.url(forResource: "Credits", withExtension: "html") == nil)

    let config = makeRBMenuBarAppConfig()
    helpURL = config.helpURL
    acknowledgements = config.acknowledgements

    // MARK: - Migrations

    migrateAnalytics()
    migrateCommandPaletteDefaults()
    // Hosting app migrations run after our built-in migrations.
    config.performMigrations()

    // MARK: - Menu Bar

    let settingsSelector = #selector(orderFrontSettingsWindow(_:))
    app.mainMenu = .menuBar {
      NSMenuItem.applicationMenu(aboutTarget: self, settingsAction: settingsSelector, settingsTarget: self)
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
    let checkForUpdatesMenuItem = NSMenuItem.CheckForUpdates(
      action: #selector(checkForUpdates(_:)),
      target: self,
    )
    menuItems.append(
      contentsOf: makeMenuItems(
        settingsSelector: settingsSelector,
        checkForUpdatesMenuItem: checkForUpdatesMenuItem,
        target: self,
      )
    )
    menuItems.append(contentsOf: config.debugMenuItems)

    let generalMenu = NSMenu(String.appName) {
      dropdown
      menuItems
    }

    // MARK: - License

    if let licensing = config.licensing {
      Task {
        await licenseManagerClient.start(
          productID: licensing.storeID,
          serverURL: config.licenseServerURL,
          usageLimit: licensing.trialUsageLimit,
        )
        await migrateLegacyLicense(productID: licensing.storeID)
      }
    }

    // MARK: - Crash Reports

    if let crashReportEmail = config.crashReportEmail {
      CrashReporterWindow.showModalIfNeeded(email: crashReportEmail)
    }

    sparkleClient.start()
    preferredScreenClient.start()
    updatesObservationTask?.cancel()
    updatesObservationTask = Task { [weak self, sparkleClient] in
      for await state in sparkleClient.updates() {
        guard self != nil else { return }
        checkForUpdatesMenuItem.title = state.menuItemTitle
      }
    }

    // MARK: - Analytics

    if let analyticsAppID = config.analyticsAppID {
      analyticsServiceClient.start(appID: analyticsAppID)
    }

    // MARK: - Status Item

    switch config.statusItemImage {
    case .named(let name):
      statusItem.button?.image = NSImage(named: name)
    case .systemSymbol(let name, let accessibilityDescription):
      statusItem.button?.image = NSImage(
        systemSymbolName: name,
        accessibilityDescription: accessibilityDescription,
      )
    }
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

    if let onboarding = config.onboarding {
      NSApplication.shared.setActivationPolicy(.regular)
      _ = OnboardingController.onboardIfNeeded(
        permissions: config.permissions,
        statusItem: statusItem,
        analyticsAppID: config.analyticsAppID,
        onboardingWindowWidth: onboarding.windowWidth,
        customView: onboarding.customView,
      )
    }
    NSApplication.shared.setActivationPolicy(.accessory)

    // MARK: - Settings

    let settingsPanes = makeSettingsPanes(
      statusItem: statusItem,
      permissions: config.permissions,
      leadingGeneralSettingsView: config.leadingGeneralSettingsView,
      showsPreferredScreenSetting: config.showsPreferredScreenSetting,
      showsInputSourceSetting: config.showsInputSourceSetting,
      analyticsAppID: config.analyticsAppID,
      storeID: config.licensing?.storeID,
      purchaseURL: config.purchaseURL,
      extraPanes: config.settingsPanes,
    )
    settingsWindowController.setPanes(settingsPanes)
  }

  open func applicationSupportsSecureRestorableState(_: NSApplication) -> Bool {
    true
  }

  @objc
  open func checkForUpdates(_ sender: Any?) {
    orderFrontSettingsWindow(sender)
    settingsWindowController.openPane(identifier: .general)
    sparkleClient.checkForUpdates()
  }

  @objc
  open func orderFrontStandardAboutPanel(_: Any?) {
    NSApp.activate(ignoringOtherApps: true)
    var options = [NSApplication.AboutPanelOptionKey: Any]()
    if let credits = makeCreditsAttributedString(from: acknowledgements) {
      options[.credits] = credits
    }
    NSApplication.shared.orderFrontStandardAboutPanel(options: options)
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
    settingsWindowController.openPane(identifier: .license)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  @objc
  open func openOnlineHelp(_: Any?) {
    guard let helpURL else { return }
    NSWorkspace.shared.open(helpURL)
  }

  // MARK: Public

  public let generalMenuButton: NSPopUpButton = {
    let button = NSPopUpButton(frame: .zero, pullsDown: true)
    button.bezelStyle = .toolbar
    return button
  }()

  public let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  public let settingsWindowController = SettingsWindowController()

  // MARK: Private

  @Dependency(\.analyticsServiceClient) private var analyticsServiceClient
  @Dependency(\.licenseManagerClient) private var licenseManagerClient
  @Dependency(\.preferredScreenClient) private var preferredScreenClient
  @Dependency(\.sparkleClient) private var sparkleClient

  private var helpURL: URL?
  private var updatesObservationTask: Task<Void, Never>?
  private var acknowledgements = [Acknowledgement]()
}
