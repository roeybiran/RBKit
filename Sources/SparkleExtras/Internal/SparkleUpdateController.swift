import Foundation
import os
import RBKit
import Sparkle

// MARK: - SparkleUpdateController

@MainActor
final class SparkleUpdateController: NSObject {

  // MARK: Lifecycle

  init(
    hostBundle: Bundle = .main,
    applicationBundle: Bundle = .main,
  ) {
    self.hostBundle = hostBundle
    self.applicationBundle = applicationBundle
    injectedUpdater = nil
    super.init()
  }

  init(updater: any SparkleUpdaterProtocol) {
    hostBundle = .main
    applicationBundle = .main
    injectedUpdater = updater
    super.init()
  }

  // MARK: Internal

  private(set) var state = UpdateState.idle {
    didSet {
      for continuation in streamContinuations.values {
        continuation.yield(state)
      }
    }
  }

  func updates() -> AsyncStream<UpdateState> {
    AsyncStream { continuation in
      let id = UUID()
      streamContinuations[id] = continuation
      continuation.yield(state)
      continuation.onTermination = { [weak self] _ in
        Task { @MainActor in
          self?.streamContinuations.removeValue(forKey: id)
        }
      }
    }
  }

  func start() {
    guard !hasStarted else { return }
    hasStarted = true
    do {
      try updater.start()
    } catch {
      hasStarted = false
      log.os.error("Failed to start Sparkle updater: \(error.localizedDescription, privacy: .public)")
      state = .error(error.localizedDescription)
    }
  }

  func checkForUpdates() {
    switch state {
    case .checking, .available, .downloading, .extracting, .readyToInstall, .installing:
      return
    case .idle, .upToDate, .informationOnly, .error:
      break
    }
    guard updater.canCheckForUpdates else { return }
    updater.checkForUpdates()
  }

  func downloadAndInstall() {
    guard case .available = state else { return }
    guard let handler = downloadHandler else { return }
    downloadHandler = nil
    dismissHandler = nil
    handler()
  }

  func cancel() {
    if let handler = cancelHandler {
      cancelHandler = nil
      handler()
    } else if let handler = dismissHandler {
      downloadHandler = nil
      dismissHandler = nil
      currentInfo = nil
      handler()
      state = .idle
    }
  }

  func installAndRelaunch() {
    guard case .readyToInstall(let info) = state else { return }
    guard let handler = installHandler else { return }
    installHandler = nil
    state = .installing(info)
    handler()
  }

  func lastUpdateCheckDate() -> Date? {
    updater.lastUpdateCheckDate
  }

  // MARK: Private

  private let log = RBLogger("SparkleUpdateController")
  private let hostBundle: Bundle
  private let applicationBundle: Bundle
  private let injectedUpdater: (any SparkleUpdaterProtocol)?

  private lazy var liveUpdater = SPUUpdater(
    hostBundle: hostBundle,
    applicationBundle: applicationBundle,
    userDriver: self,
    delegate: self,
  )

  private var hasStarted = false
  private var currentInfo: UpdateInfo?
  private var cancelHandler: (() -> Void)?
  private var downloadHandler: (() -> Void)?
  private var dismissHandler: (() -> Void)?
  private var installHandler: (() -> Void)?
  private var streamContinuations = [UUID: AsyncStream<UpdateState>.Continuation]()

  private var updater: any SparkleUpdaterProtocol {
    injectedUpdater ?? liveUpdater
  }

  private func clearPendingHandlers() {
    cancelHandler = nil
    downloadHandler = nil
    dismissHandler = nil
    installHandler = nil
  }

  private func makeOneShot(_ block: @escaping () -> Void) -> () -> Void {
    var called = false
    return {
      guard !called else { return }
      called = true
      block()
    }
  }

  private func makeOneShot<T>(_ block: @escaping (T) -> Void) -> (T) -> Void {
    var called = false
    return { value in
      guard !called else { return }
      called = true
      block(value)
    }
  }
}

// MARK: SPUUserDriver

extension SparkleUpdateController: SPUUserDriver {
  func show(_: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void) {
    log.verbose("SPUUserDriver.show(_:reply:)")
    reply(
      SUUpdatePermissionResponse(
        automaticUpdateChecks: updater.automaticallyChecksForUpdates,
        automaticUpdateDownloading: updater.automaticallyDownloadsUpdates as NSNumber,
        sendSystemProfile: updater.sendsSystemProfile,
      )
    )
  }

  func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
    log.verbose("SPUUserDriver.showUserInitiatedUpdateCheck(cancellation:)")
    cancelHandler = makeOneShot(cancellation)
    state = .checking
  }

  func showUpdateFound(
    with appcastItem: SUAppcastItem,
    state userUpdateState: SPUUserUpdateState,
    reply: @escaping (SPUUserUpdateChoice) -> Void,
  ) {
    handleUpdateFound(info: UpdateInfo(appcastItem), stage: userUpdateState.stage, reply: reply)
  }

  func handleUpdateFound(
    info: UpdateInfo,
    stage: SPUUserUpdateStage,
    reply: @escaping (SPUUserUpdateChoice) -> Void,
  ) {
    log.verbose("SPUUserDriver.showUpdateFound version=\(info.version) stage=\(stage.rawValue)")
    cancelHandler = nil
    let oneShotReply = makeOneShot(reply)

    if info.isInformationOnly {
      currentInfo = nil
      downloadHandler = nil
      dismissHandler = nil
      state = .informationOnly(info)
      oneShotReply(.dismiss)
      return
    }

    currentInfo = info
    if stage == .installing {
      downloadHandler = nil
      dismissHandler = nil
      installHandler = { oneShotReply(.install) }
      state = .readyToInstall(info)
      return
    }

    downloadHandler = { oneShotReply(.install) }
    dismissHandler = { oneShotReply(.dismiss) }
    state = .available(info)
  }

  func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {
    log.verbose("SPUUserDriver.showUpdateReleaseNotes(with:)")
    guard let html = String(data: downloadData.data, encoding: .utf8), !html.isEmpty else { return }
    currentInfo?.releaseNotes = html
    state.updateInfo?.releaseNotes = html
  }

  func showUpdateReleaseNotesFailedToDownloadWithError(_ error: any Error) {
    log.verbose("SPUUserDriver.showUpdateReleaseNotesFailedToDownloadWithError: \(error.localizedDescription)")
  }

  func showUpdateNotFoundWithError(_ error: any Error, acknowledgement: @escaping () -> Void) {
    log.verbose("SPUUserDriver.showUpdateNotFoundWithError: \(error.localizedDescription)")
    clearPendingHandlers()
    currentInfo = nil
    state = .upToDate
    acknowledgement()
  }

  func showUpdaterError(_ error: any Error, acknowledgement: @escaping () -> Void) {
    log.os.error("SPUUserDriver.showUpdaterError: \(error.localizedDescription, privacy: .public)")
    clearPendingHandlers()
    currentInfo = nil
    state = .error(error.localizedDescription)
    acknowledgement()
  }

  func showDownloadInitiated(cancellation: @escaping () -> Void) {
    log.verbose("SPUUserDriver.showDownloadInitiated(cancellation:)")
    downloadHandler = nil
    dismissHandler = nil
    cancelHandler = makeOneShot(cancellation)
    state = .downloading(info: currentInfo, receivedBytes: 0, expectedBytes: nil, isCancellable: true)
  }

  func showDownloadDidReceiveExpectedContentLength(_ expectedContentLength: UInt64) {
    log.verbose("SPUUserDriver.showDownloadDidReceiveExpectedContentLength: \(expectedContentLength)")
    guard case .downloading(let info, let received, _, let isCancellable) = state else { return }
    let expected = expectedContentLength > 0 ? expectedContentLength : nil
    state = .downloading(info: info, receivedBytes: received, expectedBytes: expected, isCancellable: isCancellable)
  }

  func showDownloadDidReceiveData(ofLength length: UInt64) {
    guard case .downloading(let info, let received, let expected, let isCancellable) = state else { return }
    state = .downloading(
      info: info,
      receivedBytes: received + length,
      expectedBytes: expected,
      isCancellable: isCancellable,
    )
  }

  func showDownloadDidStartExtractingUpdate() {
    log.verbose("SPUUserDriver.showDownloadDidStartExtractingUpdate")
    cancelHandler = nil
    state = .extracting(info: currentInfo, progress: 0)
  }

  func showExtractionReceivedProgress(_ progress: Double) {
    let clamped = max(0, min(progress, 1))
    state = .extracting(info: currentInfo, progress: clamped)
  }

  func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
    log.verbose("SPUUserDriver.showReady(toInstallAndRelaunch:)")
    cancelHandler = nil
    downloadHandler = nil
    dismissHandler = nil
    let info = currentInfo ?? UpdateInfo(version: "")
    let oneShotReply = makeOneShot(reply)
    installHandler = { oneShotReply(.install) }
    state = .readyToInstall(info)
  }

  func showInstallingUpdate(
    withApplicationTerminated applicationTerminated: Bool,
    retryTerminatingApplication _: @escaping () -> Void,
  ) {
    log.verbose("SPUUserDriver.showInstallingUpdate applicationTerminated=\(applicationTerminated)")
    clearPendingHandlers()
    state = .installing(currentInfo)
  }

  func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
    log.verbose("SPUUserDriver.showUpdateInstalledAndRelaunched relaunched=\(relaunched)")
    clearPendingHandlers()
    currentInfo = nil
    state = .idle
    acknowledgement()
  }

  func dismissUpdateInstallation() {
    log.verbose("SPUUserDriver.dismissUpdateInstallation")
    cancelHandler = nil
    downloadHandler = nil
    dismissHandler = nil
    if state.isBusy || state.isAvailablePrompt {
      currentInfo = nil
      state = .idle
    }
  }
}

// MARK: SPUUpdaterDelegate

extension SparkleUpdateController: SPUUpdaterDelegate {
  func updater(_: SPUUpdater, willDownloadUpdate item: SUAppcastItem, with _: NSMutableURLRequest) {
    handleWillDownloadUpdate(info: UpdateInfo(item))
  }

  func handleWillDownloadUpdate(info: UpdateInfo) {
    currentInfo = info
    if case .downloading = state { return }
    state = .downloading(info: info, receivedBytes: 0, expectedBytes: nil, isCancellable: false)
  }

  func updater(_: SPUUpdater, willExtractUpdate item: SUAppcastItem) {
    handleWillExtractUpdate(info: UpdateInfo(item))
  }

  func handleWillExtractUpdate(info: UpdateInfo) {
    currentInfo = info
    if case .extracting = state { return }
    state = .extracting(info: info, progress: nil)
  }

  func updater(
    _: SPUUpdater,
    willInstallUpdateOnQuit item: SUAppcastItem,
    immediateInstallationBlock immediateInstallHandler: @escaping () -> Void,
  ) -> Bool {
    handleWillInstallUpdateOnQuit(info: UpdateInfo(item), immediateInstallationBlock: immediateInstallHandler)
  }

  func handleWillInstallUpdateOnQuit(
    info: UpdateInfo,
    immediateInstallationBlock immediateInstallHandler: @escaping () -> Void,
  ) -> Bool {
    log.verbose("SPUUpdaterDelegate.willInstallUpdateOnQuit version=\(info.version)")
    currentInfo = info
    cancelHandler = nil
    downloadHandler = nil
    dismissHandler = nil
    installHandler = makeOneShot(immediateInstallHandler)
    state = .readyToInstall(info)
    return true
  }

  func updater(_: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error _: (any Error)?) {
    guard updateCheck == .updatesInBackground else { return }
    switch state {
    case .downloading(_, _, _, isCancellable: false), .extracting(_, progress: nil):
      currentInfo = nil
      state = .idle

    default:
      break
    }
  }
}

extension UpdateState {
  fileprivate var isAvailablePrompt: Bool {
    if case .available = self {
      return true
    }
    return false
  }
}
