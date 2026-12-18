import AppKit
import Dependencies
import Foundation
import Observation

@MainActor
@Observable
final class CrashReporterViewModel {

  // MARK: Lifecycle

  init(report: CrashReport, email: String) {
    self.report = report
    self.email = email
  }

  // MARK: Internal

  let report: CrashReport
  let email: String
  private(set) var showCopied = false
  private(set) var copyFailed = false

  var copyButtonIcon: String {
    copyFailed ? "xmark.circle" : "checkmark.circle"
  }

  var copyButtonText: String {
    copyFailed ? "Failed" : "Copied"
  }

  var copiedLabelOpacity: Double {
    showCopied ? 1 : 0
  }

  var defaultLabelOpacity: Double {
    showCopied ? 0 : 1
  }

  var isCopyButtonDisabled: Bool {
    showCopied
  }

  var isCopiedLabelAccessibilityHidden: Bool {
    !showCopied
  }

  var isDefaultLabelAccessibilityHidden: Bool {
    showCopied
  }

  static func create() -> CrashReporterViewModel {
    CrashReporterViewModel(
      report: CrashReport(
        url: URL(fileURLWithPath: "/"),
        date: Date(),
        contents: "",
      ),
      email: String.EMAIL,
    )
  }

  func copyToClipboard() {
    nsPasteboardClient.clearContents()
    let result = nsPasteboardClient.setString(string: report.contents, dataType: .string)
    copyFailed = !result
    showCopied = true

    Task { [weak self] in
      guard let self else { return }
      try? await continuousClock.sleep(for: .seconds(2))
      showCopied = false
    }
  }

  func emailReport() {
    var components = URLComponents(string: "mailto:\(email)")
    var queryItems = [URLQueryItem]()
    queryItems.append(URLQueryItem(name: "subject", value: "\(Bundle.main.appName) Crash Report"))
    queryItems.append(URLQueryItem(name: "body", value: report.contents))
    components?.queryItems = queryItems

    if let url = components?.url {
      _ = nsWorkspaceClient.open(url: url)
    }
    close()
  }

  func revealInFinder() {
    nsWorkspaceClient.activateFileViewerSelecting(fileURLs: [report.url])
  }

  func close() {
    nsApplicationClient.stopModal()
  }

  // MARK: Private

  @ObservationIgnored @Dependency(\.nsPasteboardClient) private var nsPasteboardClient
  @ObservationIgnored @Dependency(\.nsWorkspaceClient) private var nsWorkspaceClient
  @ObservationIgnored @Dependency(\.nsApplicationClient) private var nsApplicationClient
  @ObservationIgnored @Dependency(\.continuousClock) private var continuousClock

}
