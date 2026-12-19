import AppKit
import Dependencies
import Foundation
import IssueReporting
import Sharing

@MainActor
final class PreferredScreenManager {

  // MARK: Lifecycle

  deinit {
    screenUpdatesTask?.cancel()
  }

  // MARK: Internal

  @Dependency(\.nsEventClient) var nsEventClient
  @Dependency(\.notificationCenter) var notificationCenter
  @Dependency(\.screenClient) var screenClient

  func start() {
    guard !hasStarted else { return }
    hasStarted = true
    screens = screenClient.screens()
    let notification = NSApplication.didChangeScreenParametersNotification
    let notificationCenter = notificationCenter
    let screenClient = screenClient
    screenUpdatesTask = Task { [weak self] in
      guard let self else { return }
      for await _ in notificationCenter.notifications(named: notification) {
        screens = screenClient.screens()
      }
    }
  }

  func getPreferredScreen() -> Screen? {
    if !hasStarted {
      reportIssue("PreferredScreenClient.start() must be called before calling preferredScreen()")
    }
    let availableScreens = hasStarted ? screens : screenClient.screens()

    switch preferredScreen {
    case .withMouseCursor:
      let mouseLocation = nsEventClient.mouseLocation()
      return availableScreens.first { $0.frame.contains(mouseLocation) }

    case .withMenuBar:
      return availableScreens.first

    case .withKeyboardFocus:
      return screenClient.main()
    }
  }

  // MARK: Private

  private var hasStarted = false
  private var screens = [Screen]()
  private var screenUpdatesTask: Task<Void, Never>?
  @Shared(.commandPalettePreferredScreen) private var preferredScreen = .withKeyboardFocus

}
