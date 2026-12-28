import Foundation
import Sparkle
import Testing
@testable import SparkleExtras

// MARK: - SparkleUpdateControllerTests

@MainActor
struct SparkleUpdateControllerTests {

  @Test
  func `start() succeeds once and is idempotent`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    sut.start()
    sut.start()

    #expect(updater.startCallCount == 1)
    #expect(sut.state == .idle)
  }

  @Test
  func `start() failure sets error state and allows retry`() {
    let updater = MockSparkleUpdater()
    updater.startError = TestError(message: "Misconfigured feed")
    let sut = SparkleUpdateController(updater: updater)

    sut.start()
    #expect(sut.state == .error("Misconfigured feed"))
    #expect(updater.startCallCount == 1)

    updater.startError = nil
    sut.start()
    #expect(updater.startCallCount == 2)
  }

  @Test
  func `checkForUpdates() forwards when idle, upToDate, error, or informationOnly`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 1)

    sut.showUpdateNotFoundWithError(TestError(message: "No update"), acknowledgement: { })
    #expect(sut.state == .upToDate)
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 2)

    sut.showUpdaterError(TestError(message: "Offline"), acknowledgement: { })
    #expect(sut.state == .error("Offline"))
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 3)

    sut.handleUpdateFound(
      info: UpdateInfo(version: "2.0.0", isInformationOnly: true),
      stage: .notDownloaded,
      reply: { _ in },
    )
    #expect(sut.state.isUpdateAvailable)
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 4)
  }

  @Test
  func `checkForUpdates() is no-op when canCheckForUpdates is false`() {
    let updater = MockSparkleUpdater()
    updater.canCheckForUpdates = false
    let sut = SparkleUpdateController(updater: updater)

    sut.checkForUpdates()

    #expect(updater.checkForUpdatesCallCount == 0)
  }

  @Test
  func `checkForUpdates() is idempotent during active or staged states`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    sut.showUserInitiatedUpdateCheck(cancellation: { })
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 0)

    sut.handleUpdateFound(
      info: UpdateInfo(version: "2.0.0"),
      stage: .notDownloaded,
      reply: { _ in },
    )
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 0)

    sut.showDownloadInitiated(cancellation: { })
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 0)

    sut.showDownloadDidStartExtractingUpdate()
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 0)

    sut.showReady(toInstallAndRelaunch: { _ in })
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 0)

    sut.showInstallingUpdate(withApplicationTerminated: false, retryTerminatingApplication: { })
    sut.checkForUpdates()
    #expect(updater.checkForUpdatesCallCount == 0)
  }

  @Test
  func `full manual update lifecycle from check to install and relaunch`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    sut.showUserInitiatedUpdateCheck(cancellation: { })
    #expect(sut.state == .checking)

    let expectedInfo = UpdateInfo(version: "2.1.0")
    var foundChoices = [SPUUserUpdateChoice]()
    sut.handleUpdateFound(
      info: expectedInfo,
      stage: .notDownloaded,
      reply: { foundChoices.append($0) },
    )
    #expect(sut.state == .available(expectedInfo))

    sut.downloadAndInstall()
    sut.downloadAndInstall()
    #expect(foundChoices == [.install])

    sut.showDownloadInitiated(cancellation: { })
    #expect(sut.state == .downloading(info: expectedInfo, receivedBytes: 0, expectedBytes: nil, isCancellable: true))

    sut.showDownloadDidReceiveExpectedContentLength(0)
    #expect(sut.state == .downloading(info: expectedInfo, receivedBytes: 0, expectedBytes: nil, isCancellable: true))

    sut.showDownloadDidReceiveExpectedContentLength(1000)
    #expect(sut.state == .downloading(info: expectedInfo, receivedBytes: 0, expectedBytes: 1000, isCancellable: true))

    sut.showDownloadDidReceiveData(ofLength: 400)
    sut.showDownloadDidReceiveData(ofLength: 700)
    #expect(sut.state == .downloading(info: expectedInfo, receivedBytes: 1100, expectedBytes: 1000, isCancellable: true))

    sut.showDownloadDidStartExtractingUpdate()
    #expect(sut.state == .extracting(info: expectedInfo, progress: 0))

    sut.showExtractionReceivedProgress(-0.2)
    #expect(sut.state == .extracting(info: expectedInfo, progress: 0))

    sut.showExtractionReceivedProgress(0.5)
    #expect(sut.state == .extracting(info: expectedInfo, progress: 0.5))

    sut.showExtractionReceivedProgress(1.4)
    #expect(sut.state == .extracting(info: expectedInfo, progress: 1))

    var readyChoices = [SPUUserUpdateChoice]()
    sut.showReady(toInstallAndRelaunch: { readyChoices.append($0) })
    #expect(sut.state == .readyToInstall(expectedInfo))

    sut.installAndRelaunch()
    sut.installAndRelaunch()
    #expect(readyChoices == [.install])
    #expect(sut.state == .installing(expectedInfo))

    var ackCount = 0
    sut.showUpdateInstalledAndRelaunched(true, acknowledgement: { ackCount += 1 })
    #expect(ackCount == 1)
    #expect(sut.state == .idle)
  }

  @Test
  func `showUpdateFound with information-only item replies dismiss and never install`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    let info = UpdateInfo(version: "3.0.0", isInformationOnly: true)
    var choices = [SPUUserUpdateChoice]()
    sut.handleUpdateFound(
      info: info,
      stage: .notDownloaded,
      reply: { choices.append($0) },
    )

    #expect(choices == [.dismiss])
    #expect(sut.state == .informationOnly(info))
  }

  @Test
  func `showUpdateFound with installing stage transitions directly to readyToInstall`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    let info = UpdateInfo(version: "2.5.0")
    var choices = [SPUUserUpdateChoice]()
    sut.handleUpdateFound(
      info: info,
      stage: .installing,
      reply: { choices.append($0) },
    )

    #expect(sut.state == .readyToInstall(info))
    #expect(choices.isEmpty)

    sut.installAndRelaunch()
    #expect(choices == [.install])
  }

  @Test
  func `showUpdateNotFoundWithError acknowledges immediately and survives dismissUpdateInstallation`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    var ackCount = 0
    sut.showUpdateNotFoundWithError(TestError(message: "Up to date"), acknowledgement: { ackCount += 1 })

    #expect(ackCount == 1)
    #expect(sut.state == .upToDate)

    sut.dismissUpdateInstallation()
    #expect(sut.state == .upToDate)
  }

  @Test
  func `showUpdaterError acknowledges immediately and survives dismissUpdateInstallation`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    var ackCount = 0
    sut.showUpdaterError(TestError(message: "Network failure"), acknowledgement: { ackCount += 1 })

    #expect(ackCount == 1)
    #expect(sut.state == .error("Network failure"))

    sut.dismissUpdateInstallation()
    #expect(sut.state == .error("Network failure"))
  }

  @Test
  func `cancel() invokes checking, downloading, and available handlers at most once`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    var checkCancelCount = 0
    sut.showUserInitiatedUpdateCheck(cancellation: { checkCancelCount += 1 })
    sut.cancel()
    sut.cancel()
    #expect(checkCancelCount == 1)

    sut.dismissUpdateInstallation()
    #expect(sut.state == .idle)

    var downloadCancelCount = 0
    sut.showDownloadInitiated(cancellation: { downloadCancelCount += 1 })
    sut.cancel()
    sut.cancel()
    #expect(downloadCancelCount == 1)

    sut.dismissUpdateInstallation()
    #expect(sut.state == .idle)

    var availableChoices = [SPUUserUpdateChoice]()
    sut.handleUpdateFound(
      info: UpdateInfo(version: "2.0.0"),
      stage: .notDownloaded,
      reply: { availableChoices.append($0) },
    )
    sut.cancel()
    sut.cancel()
    #expect(availableChoices == [.dismiss])
    #expect(sut.state == .idle)
  }

  @Test
  func `background auto-download delegate lifecycle transitions to readyToInstall and invokes immediate install`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)
    let info = UpdateInfo(version: "4.0.0")

    sut.handleWillDownloadUpdate(info: info)
    #expect(sut.state == .downloading(info: info, receivedBytes: 0, expectedBytes: nil, isCancellable: false))

    sut.handleWillExtractUpdate(info: info)
    #expect(sut.state == .extracting(info: info, progress: nil))

    var immediateInstallCount = 0
    let handled = sut.handleWillInstallUpdateOnQuit(info: info) {
      immediateInstallCount += 1
    }
    #expect(handled)
    #expect(sut.state == .readyToInstall(info))

    sut.dismissUpdateInstallation()
    #expect(sut.state == .readyToInstall(info))

    sut.installAndRelaunch()
    sut.installAndRelaunch()
    #expect(immediateInstallCount == 1)
    #expect(sut.state == .installing(info))
  }

  @Test
  func `background update cycle failure silently resets background downloading state to idle`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)
    let dummyUpdater = makeDummySPUUpdater(driver: sut)
    let info = UpdateInfo(version: "4.0.0")

    sut.handleWillDownloadUpdate(info: info)
    #expect(sut.state == .downloading(info: info, receivedBytes: 0, expectedBytes: nil, isCancellable: false))

    sut.updater(dummyUpdater, didFinishUpdateCycleFor: .updatesInBackground, error: TestError(message: "Timeout"))
    #expect(sut.state == .idle)
  }

  @Test
  func `updates() stream replays current state and broadcasts to multiple subscribers`() async {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)

    var firstIterator = sut.updates().makeAsyncIterator()
    #expect(await firstIterator.next() == .idle)

    sut.showUserInitiatedUpdateCheck(cancellation: { })
    #expect(await firstIterator.next() == .checking)

    var secondIterator = sut.updates().makeAsyncIterator()
    #expect(await secondIterator.next() == .checking)

    sut.showUpdateNotFoundWithError(TestError(message: "Up to date"), acknowledgement: { })
    #expect(await firstIterator.next() == .upToDate)
    #expect(await secondIterator.next() == .upToDate)
  }

  @Test
  func `lastUpdateCheckDate() forwards from updater`() {
    let updater = MockSparkleUpdater()
    let date = Date(timeIntervalSince1970: 1_700_000_000)
    updater.lastUpdateCheckDate = date
    let sut = SparkleUpdateController(updater: updater)

    #expect(sut.lastUpdateCheckDate() == date)
  }

  @Test
  func `UpdateState computed properties cover all cases`() {
    let info = UpdateInfo(version: "2.0.0")
    let emptyInfo = UpdateInfo(SUAppcastItem.empty())
    #expect(emptyInfo.version.isEmpty)

    #expect(UpdateState.idle.readyUpdate == nil)
    #expect(UpdateState.readyToInstall(info).readyUpdate == info)

    #expect(UpdateState.idle.updateInfo == nil)
    #expect(UpdateState.checking.updateInfo == nil)
    #expect(UpdateState.upToDate.updateInfo == nil)
    #expect(UpdateState.error("err").updateInfo == nil)
    #expect(UpdateState.available(info).updateInfo == info)
    #expect(UpdateState.downloading(info: info, receivedBytes: 1, expectedBytes: 2, isCancellable: true).updateInfo == info)
    #expect(UpdateState.extracting(info: info, progress: 0.5).updateInfo == info)
    #expect(UpdateState.readyToInstall(info).updateInfo == info)
    #expect(UpdateState.installing(info).updateInfo == info)
    #expect(UpdateState.informationOnly(info).updateInfo == info)

    #expect(!UpdateState.idle.isBusy)
    #expect(UpdateState.checking.isBusy)
    #expect(UpdateState.downloading(info: info, receivedBytes: 0, expectedBytes: nil, isCancellable: false).isBusy)
    #expect(UpdateState.extracting(info: info, progress: nil).isBusy)
    #expect(UpdateState.installing(info).isBusy)
    #expect(!UpdateState.readyToInstall(info).isBusy)
  }

  @Test
  func `SPUUserDriver permission, release notes, focus, and delegate forwarders work cleanly`() {
    let updater = MockSparkleUpdater()
    updater.automaticallyChecksForUpdates = true
    updater.automaticallyDownloadsUpdates = true
    updater.sendsSystemProfile = false
    let sut = SparkleUpdateController(updater: updater)
    let dummyUpdater = makeDummySPUUpdater(driver: sut)

    var permissionResponse: SUUpdatePermissionResponse?
    sut.show(SPUUpdatePermissionRequest(systemProfile: [])) { response in
      permissionResponse = response
    }
    #expect(permissionResponse?.automaticUpdateChecks == true)
    #expect(permissionResponse?.automaticUpdateDownloading?.boolValue == true)
    #expect(permissionResponse?.sendSystemProfile == false)

    sut.showUpdateReleaseNotesFailedToDownloadWithError(TestError(message: "Notes error"))

    sut.handleUpdateFound(info: UpdateInfo(version: "1.2.0"), stage: .notDownloaded, reply: { _ in })
    sut.dismissUpdateInstallation()
    #expect(sut.state == .idle)

    let emptyItem = SUAppcastItem.empty()
    sut.updater(dummyUpdater, willDownloadUpdate: emptyItem, with: NSMutableURLRequest(url: URL(filePath: "/tmp")))
    #expect(sut.state.isBusy)

    sut.updater(dummyUpdater, willExtractUpdate: emptyItem)
    #expect(sut.state.isBusy)

    let handled = sut.updater(dummyUpdater, willInstallUpdateOnQuit: emptyItem, immediateInstallationBlock: { })
    #expect(handled)
    #expect(sut.state.readyUpdate != nil)

    sut.updater(dummyUpdater, didFinishUpdateCycleFor: .updatesInBackground, error: nil)
    #expect(sut.state.readyUpdate != nil)
  }

  @Test
  func `showUpdateReleaseNotes updates current state`() {
    let updater = MockSparkleUpdater()
    let sut = SparkleUpdateController(updater: updater)
    let info = UpdateInfo(version: "2.3.0")

    sut.handleUpdateFound(info: info, stage: .notDownloaded, reply: { _ in })
    #expect(sut.state == .available(info))

    sut.showUpdateReleaseNotes(with: StubDownloadData(data: Data("<p>Bug fixes</p>".utf8)))
    #expect(sut.state == .available(UpdateInfo(version: "2.3.0", releaseNotes: "<p>Bug fixes</p>")))
  }
}

// MARK: - MockSparkleUpdater

@MainActor
private final class MockSparkleUpdater: SparkleUpdaterProtocol {
  var canCheckForUpdates = true
  var automaticallyChecksForUpdates = true
  var automaticallyDownloadsUpdates = true
  var sendsSystemProfile = false
  var lastUpdateCheckDate: Date?
  var startError: (any Error)?
  var startCallCount = 0
  var checkForUpdatesCallCount = 0

  func start() throws {
    startCallCount += 1
    if let startError {
      throw startError
    }
  }

  func checkForUpdates() {
    checkForUpdatesCallCount += 1
  }
}

// MARK: - StubDownloadData

private final class StubDownloadData: SPUDownloadData {

  // MARK: Lifecycle

  init(data: Data) {
    _data = data
    super.init()
  }

  required init?(coder _: NSCoder) {
    nil
  }

  // MARK: Internal

  override var data: Data {
    _data
  }

  // MARK: Private

  private let _data: Data
}

// MARK: - TestError

private struct TestError: LocalizedError {
  let message: String

  var errorDescription: String? {
    message
  }
}

@MainActor
private func makeDummySPUUpdater(driver: SparkleUpdateController) -> SPUUpdater {
  SPUUpdater(hostBundle: .main, applicationBundle: .main, userDriver: driver, delegate: driver)
}
