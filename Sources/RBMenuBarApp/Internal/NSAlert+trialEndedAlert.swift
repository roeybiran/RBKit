import AppKit
import Dependencies
import LicenseKit
import RBKit

extension NSAlertClient {
  @available(*, deprecated, message: "Use TrialExpiredText to present a custom trial-expired UI instead.")
  @MainActor
  public func runTrialExpiredModal(
    purchaseURL: URL,
    showLicensePane: @MainActor () -> Void,
  ) {
    @Dependency(\.nsApplicationClient) var nsApplicationClient
    @Dependency(\.nsWorkspaceClient) var nsWorkspaceClient

    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = TrialExpiredText.title
    alert.informativeText = TrialExpiredText.message()
    alert.addButton(withTitle: TrialExpiredText.buyButtonTitle)
    alert.addButton(withTitle: TrialExpiredText.enterLicenseButtonTitle)
    alert.addButton(withTitle: TrialExpiredText.quitButtonTitle)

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
