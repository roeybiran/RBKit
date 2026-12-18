import Foundation
import os
import RBKit
import Sparkle

// MARK: - SparkleManager

@MainActor
final class SparkleManager: NSObject {

  // MARK: Lifecycle

  init(
    hostBundle: Bundle = .main,
    applicationBundle: Bundle = .main,
  ) {
    self.hostBundle = hostBundle
    self.applicationBundle = applicationBundle
    super.init()
  }

  // MARK: Internal

  enum State {
    case idle
    case available(
      version: String,
      releaseNotes: String?,
      isInformationOnly: Bool,
      stage: UpdateStage,
    )
    case notFound(any Error)
    case failed(any Error)
    case downloadStarted(expectedContentLength: UInt64)
    case downloadProgressed(UInt64)
    case extractionStarted
    case extractionProgressed(Double)
    case readyToInstallAndRelaunch
    case installing(applicationTerminated: Bool)
    case installedAndRelaunched(Bool)
    case dismissed

    // MARK: Internal

    enum UpdateStage {
      case notDownloaded
      case downloaded
      case installing

      init(_ updateStage: SPUUserUpdateStage) {
        switch updateStage {
        case .notDownloaded:
          self = .notDownloaded
        case .downloaded:
          self = .downloaded
        case .installing:
          self = .installing
        @unknown default:
          self = .notDownloaded
        }
      }
    }

  }

  private(set) var state = State.idle {
    didSet {
      for continuation in streamContinuations.values {
        continuation.yield(state)
      }
    }
  }

  func start() -> AsyncStream<State> {
    AsyncStream { continuation in
      let id = UUID()
      streamContinuations[id] = continuation
      continuation.onTermination = { [weak self] _ in
        Task { @MainActor in
          self?.streamContinuations.removeValue(forKey: id)
        }
      }
      do {
        try updater.start()
      } catch {
        state = .failed(error)
      }
    }
  }

  func checkForUpdates() {
    updater.checkForUpdates()
  }

  func getAutomaticallyChecksForUpdates() -> Bool {
    updater.automaticallyChecksForUpdates
  }

  func setAutomaticallyChecksForUpdates(_ newValue: Bool) {
    updater.automaticallyChecksForUpdates = newValue
  }

  func getAutomaticallyDownloadsUpdates() -> Bool {
    updater.automaticallyDownloadsUpdates
  }

  func setAutomaticallyDownloadsUpdates(_ newValue: Bool) {
    updater.automaticallyDownloadsUpdates = newValue
  }

  func getLastUpdateCheckDate() -> Date? {
    updater.lastUpdateCheckDate
  }

  // MARK: Private

  private let log = RBLogger("SparkleManager")

  /// The updater must reference this user driver, so it is created after init.
  private lazy var updater = SPUUpdater(
    hostBundle: hostBundle,
    applicationBundle: applicationBundle,
    userDriver: self,
    delegate: nil,
  )

  private let hostBundle: Bundle
  private let applicationBundle: Bundle
  private var streamContinuations = [UUID: AsyncStream<State>.Continuation]()

}

// MARK: SPUUserDriver

// https://sparkle-project.github.io/documentation/api-reference/Protocols/SPUUserDriver.html

extension SparkleManager: SPUUserDriver {
  func show(_: SPUUpdatePermissionRequest) async -> SUUpdatePermissionResponse {
    log.os.debug("SPUUserDriver.show(_:)")
    return SUUpdatePermissionResponse(
      automaticUpdateChecks: updater.automaticallyChecksForUpdates,
      automaticUpdateDownloading: updater.automaticallyDownloadsUpdates as NSNumber,
      sendSystemProfile: updater.sendsSystemProfile,
    )
  }

  func showUserInitiatedUpdateCheck(cancellation _: @escaping () -> Void) {
    log.os.debug("SPUUserDriver.showUserInitiatedUpdateCheck(cancellation:)")
  }

  func showUpdateFound(
    with appcastItem: SUAppcastItem,
    state userUpdateState: SPUUserUpdateState,
  ) async -> SPUUserUpdateChoice {
    log.os.debug(
      "SPUUserDriver.showUpdateFound(with:state:) version=\(appcastItem.displayVersionString, privacy: .public) stage=\(String(describing: userUpdateState.stage), privacy: .public)"
    )
    state = .available(
      version: appcastItem.displayVersionString,
      releaseNotes: appcastItem.itemDescription,
      isInformationOnly: appcastItem.isInformationOnlyUpdate,
      stage: State.UpdateStage(userUpdateState.stage),
    )
    return .dismiss
  }

  func showUpdateReleaseNotes(with _: SPUDownloadData) {
    log.os.debug("SPUUserDriver.showUpdateReleaseNotes(with:)")
  }

  func showUpdateReleaseNotesFailedToDownloadWithError(_ error: any Error) {
    log.os
      .debug(
        "SPUUserDriver.showUpdateReleaseNotesFailedToDownloadWithError(_:) error=\(error.localizedDescription, privacy: .public)"
      )
  }

  func showUpdateNotFoundWithError(_ error: any Error) async {
    log.os.debug("SPUUserDriver.showUpdateNotFoundWithError(_:) error=\(error.localizedDescription, privacy: .public)")
    state = .notFound(error)
  }

  func showUpdaterError(_ error: any Error) async {
    log.os.debug("SPUUserDriver.showUpdaterError(_:) error=\(error.localizedDescription, privacy: .public)")
    state = .failed(error)
  }

  func showDownloadInitiated(cancellation _: @escaping () -> Void) {
    log.os.debug("SPUUserDriver.showDownloadInitiated(cancellation:)")
  }

  func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
    log.os
      .debug(
        "SPUUserDriver.showDownloadDidReceiveExpectedContentLength(_:) expectedContentLength=\(expectedContentLength, privacy: .public)"
      )
    state = .downloadStarted(expectedContentLength: expectedContentLength)
  }

  func showDownloadDidReceiveData(ofLength length: UInt64) {
    log.os.debug("SPUUserDriver.showDownloadDidReceiveData(ofLength:) length=\(length, privacy: .public)")
    state = .downloadProgressed(length)
  }

  func showDownloadDidStartExtractingUpdate() {
    log.os.debug("SPUUserDriver.showDownloadDidStartExtractingUpdate()")
    state = .extractionStarted
  }

  func showExtractionReceivedProgress(_ progressValue: Double) {
    log.os.debug("SPUUserDriver.showExtractionReceivedProgress(_:) progressValue=\(progressValue, privacy: .public)")
    state = .extractionProgressed(max(0, min(progressValue, 1)))
  }

  func showReadyToInstallAndRelaunch() async -> SPUUserUpdateChoice {
    log.os.debug("SPUUserDriver.showReadyToInstallAndRelaunch()")
    state = .readyToInstallAndRelaunch
    return .dismiss
  }

  func showInstallingUpdate(
    withApplicationTerminated applicationTerminated: Bool,
    retryTerminatingApplication _: @escaping () -> Void,
  ) {
    log.os
      .debug(
        "SPUUserDriver.showInstallingUpdate(withApplicationTerminated:retryTerminatingApplication:) applicationTerminated=\(applicationTerminated, privacy: .public)"
      )
    state = .installing(applicationTerminated: applicationTerminated)
  }

  func showUpdateInstalledAndRelaunched(_ relaunched: Bool) async {
    log.os.debug("SPUUserDriver.showUpdateInstalledAndRelaunched(_:) relaunched=\(relaunched, privacy: .public)")
    state = .installedAndRelaunched(relaunched)
  }

  func dismissUpdateInstallation() {
    log.os.debug("SPUUserDriver.dismissUpdateInstallation()")
    state = .dismissed
  }
}
