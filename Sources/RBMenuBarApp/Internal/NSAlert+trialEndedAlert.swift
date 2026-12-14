import AppKit
import Dependencies
import RBKit

extension NSAlertClient {
  @MainActor
  public func runTrialExpiredModal(
    purchaseURL: URL,
    showLicensePane: @MainActor () -> Void,
  ) {
    @Dependency(\.nsApplicationClient) var nsApplicationClient
    @Dependency(\.nsWorkspaceClient) var nsWorkspaceClient

    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = "Trial Ended"
    alert.informativeText = """
      You've reached the usage limit for this session.
      Relaunch to evaluate further, or remove this limit by purchasing.
      If you already bought \(Bundle.main.appName), enter your license in settings.
      """
    alert.addButton(withTitle: "Buy...")
    alert.addButton(withTitle: "Enter License...")
    alert.addButton(withTitle: "Quit")

    switch runModal(alert) {
    case .alertFirstButtonReturn:
      _ = nsWorkspaceClient.open(purchaseURL)

    case .alertSecondButtonReturn:
      showLicensePane()

    case .alertThirdButtonReturn:
      nsApplicationClient.terminate(nil)

    default:
      break
    }
  }
}
