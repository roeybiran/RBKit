import ComposableArchitecture
import Foundation
import RBKit
import Testing
@testable import SparkleExtras

@MainActor
struct UpdatesSettingsFeatureTests {

  @Test
  func `task observes every lifecycle state and derives presentation`() async throws {
    let stream = AsyncStream<UpdateState>.makeStream()
    let releaseNotesURL = try #require(URL(string: "https://example.com/notes"))
    let infoURL = try #require(URL(string: "https://example.com/info"))
    let info = UpdateInfo(
      version: "2.1.0",
      releaseNotesURL: releaseNotesURL,
      infoURL: infoURL,
    )

    let store = TestStore(initialState: UpdatesSettingsFeature.State()) {
      UpdatesSettingsFeature()
    } withDependencies: {
      $0.bundleClient.main = { Bundle() }
      $0.bundleClient.object = { _, key in
        key == "CFBundleShortVersionString" ? "1.0.0" : nil
      }
      $0.sparkleClient.updates = { stream.stream }
      $0.sparkleClient.lastUpdateCheckDate = { nil }
    }

    let task = await store.send(.task) {
      $0.currentVersion = "1.0.0"
    }

    #expect(store.state.statusText == "Version 1.0.0")
    #expect(store.state.progressStyle == .none)
    #expect(store.state.primaryAction == .check)
    #expect(store.state.primaryButtonTitle == "Check for Updates")
    #expect(!store.state.isPrimaryButtonProminent)
    #expect(store.state.alert == nil)

    stream.continuation.yield(.checking)
    await store.receive(.updateStateChanged(.checking, lastUpdateCheckDate: nil)) {
      $0.updateState = .checking
    }
    #expect(store.state.statusText == "Checking for updates…")
    #expect(store.state.progressStyle == .indeterminate)
    #expect(store.state.primaryAction == .cancel)

    stream.continuation.yield(.upToDate)
    await store.receive(.updateStateChanged(.upToDate, lastUpdateCheckDate: nil)) {
      $0.updateState = .upToDate
    }
    #expect(store.state.statusText == "You're up to date — Version 1.0.0")
    #expect(store.state.progressStyle == .none)
    #expect(store.state.primaryAction == .check)

    stream.continuation.yield(.available(info))
    await store.receive(.updateStateChanged(.available(info), lastUpdateCheckDate: nil)) {
      $0.updateState = .available(info)
    }
    #expect(store.state.statusText == "Version 2.1.0 is available")
    #expect(store.state.primaryAction == .downloadAndInstall)
    #expect(store.state.primaryButtonTitle == "Download & Install")
    #expect(store.state.isPrimaryButtonProminent)
    #expect(store.state.detailAccessory == .link(title: "Release Notes", url: releaseNotesURL))

    let manualDownloading = UpdateState.downloading(
      info: info,
      receivedBytes: 500,
      expectedBytes: 1000,
      isCancellable: true,
    )
    stream.continuation.yield(manualDownloading)
    await store.receive(.updateStateChanged(manualDownloading, lastUpdateCheckDate: nil)) {
      $0.updateState = manualDownloading
    }
    #expect(store.state.statusText == "Downloading Version 2.1.0 — 50%")
    #expect(store.state.progressStyle == .determinate(0.5))
    #expect(store.state.primaryAction == .cancel)

    let backgroundDownloading = UpdateState.downloading(
      info: info,
      receivedBytes: 0,
      expectedBytes: nil,
      isCancellable: false,
    )
    stream.continuation.yield(backgroundDownloading)
    await store.receive(.updateStateChanged(backgroundDownloading, lastUpdateCheckDate: nil)) {
      $0.updateState = backgroundDownloading
    }
    #expect(store.state.statusText == "Downloading Version 2.1.0…")
    #expect(store.state.progressStyle == .indeterminate)
    #expect(store.state.primaryAction == nil)
    #expect(store.state.primaryButtonTitle == "Downloading…")
    #expect(store.state.isPrimaryButtonDisabled)

    let extracting = UpdateState.extracting(info: info, progress: 0.75)
    stream.continuation.yield(extracting)
    await store.receive(.updateStateChanged(extracting, lastUpdateCheckDate: nil)) {
      $0.updateState = extracting
    }
    #expect(store.state.statusText == "Preparing Version 2.1.0 — 75%")
    #expect(store.state.progressStyle == .determinate(0.75))
    #expect(store.state.primaryAction == nil)
    #expect(store.state.primaryButtonTitle == "Preparing…")
    #expect(store.state.isPrimaryButtonDisabled)

    stream.continuation.yield(.readyToInstall(info))
    await store.receive(.updateStateChanged(.readyToInstall(info), lastUpdateCheckDate: nil)) {
      $0.updateState = .readyToInstall(info)
    }
    #expect(store.state.statusText == "Version 2.1.0 is ready to install")
    #expect(store.state.progressStyle == .none)
    #expect(store.state.primaryAction == .installAndRelaunch)
    #expect(store.state.primaryButtonTitle == "Install and Relaunch")
    #expect(store.state.isPrimaryButtonProminent)

    stream.continuation.yield(.installing(info))
    await store.receive(.updateStateChanged(.installing(info), lastUpdateCheckDate: nil)) {
      $0.updateState = .installing(info)
    }
    #expect(store.state.statusText == "Installing update…")
    #expect(store.state.progressStyle == .indeterminate)
    #expect(store.state.primaryAction == nil)
    #expect(store.state.primaryButtonTitle == "Installing…")
    #expect(store.state.isPrimaryButtonDisabled)

    stream.continuation.yield(.informationOnly(info))
    await store.receive(.updateStateChanged(.informationOnly(info), lastUpdateCheckDate: nil)) {
      $0.updateState = .informationOnly(info)
    }
    #expect(store.state.detailAccessory == .link(title: "Learn More", url: infoURL))
    #expect(store.state.primaryAction == .check)

    stream.continuation.yield(.error("Server unreachable"))
    await store.receive(.updateStateChanged(.error("Server unreachable"), lastUpdateCheckDate: nil)) {
      $0.updateState = .error("Server unreachable")
      $0.alert = AlertState {
        TextState("Update Error")
      } actions: {
        ButtonState(action: .retry) {
          TextState("Try Again")
        }
        ButtonState(role: .cancel) {
          TextState("OK")
        }
      } message: {
        TextState("Server unreachable")
      }
    }
    #expect(store.state.statusText == "Version 1.0.0")
    #expect(store.state.primaryAction == .retry)
    #expect(store.state.primaryButtonTitle == "Check for Updates")

    stream.continuation.finish()
    await task.cancel()
  }

  @Test
  func `primaryButtonTapped dispatches to the matching SparkleClient action`() async {
    let calls = LockIsolated<[String]>([])
    let info = UpdateInfo(version: "2.0.0")

    let store = TestStore(initialState: UpdatesSettingsFeature.State(updateState: .idle)) {
      UpdatesSettingsFeature()
    } withDependencies: {
      $0.sparkleClient.checkForUpdates = { calls.withValue { $0.append("check") } }
      $0.sparkleClient.downloadAndInstall = { calls.withValue { $0.append("download") } }
      $0.sparkleClient.cancel = { calls.withValue { $0.append("cancel") } }
      $0.sparkleClient.installAndRelaunch = { calls.withValue { $0.append("install") } }
    }

    await store.send(.primaryButtonTapped)

    await store.send(.updateStateChanged(.checking, lastUpdateCheckDate: nil)) {
      $0.updateState = .checking
    }
    await store.send(.primaryButtonTapped)

    await store.send(.updateStateChanged(.available(info), lastUpdateCheckDate: nil)) {
      $0.updateState = .available(info)
    }
    await store.send(.primaryButtonTapped)

    await store.send(.updateStateChanged(.extracting(info: info, progress: 0.5), lastUpdateCheckDate: nil)) {
      $0.updateState = .extracting(info: info, progress: 0.5)
    }
    await store.send(.primaryButtonTapped)

    await store.send(.updateStateChanged(.readyToInstall(info), lastUpdateCheckDate: nil)) {
      $0.updateState = .readyToInstall(info)
    }
    await store.send(.primaryButtonTapped)

    await store.send(.updateStateChanged(.error("Failed"), lastUpdateCheckDate: nil)) {
      $0.updateState = .error("Failed")
      $0.alert = AlertState {
        TextState("Update Error")
      } actions: {
        ButtonState(action: .retry) {
          TextState("Try Again")
        }
        ButtonState(role: .cancel) {
          TextState("OK")
        }
      } message: {
        TextState("Failed")
      }
    }
    await store.send(.alert(.presented(.retry))) {
      $0.alert = nil
    }
    await store.send(.primaryButtonTapped)

    #expect(calls.value == ["check", "cancel", "download", "install", "check", "check"])
  }

  @Test
  func `idle with lastUpdateCheckDate and indeterminate extraction format status cleanly`() {
    let date = Date(timeIntervalSince1970: 1_700_000_000)
    let idleWithDate = UpdatesSettingsFeature.State(updateState: .idle, lastUpdateCheckDate: date)
    #expect(idleWithDate.statusText.hasPrefix("Last checked "))
    #expect(idleWithDate.detailAccessory == nil)

    let checking = UpdatesSettingsFeature.State(updateState: .checking)
    #expect(checking.primaryButtonTitle == "Cancel")

    let indeterminateExtract = UpdatesSettingsFeature.State(updateState: .extracting(info: nil, progress: nil))
    #expect(indeterminateExtract.statusText == "Preparing update…")
    #expect(indeterminateExtract.progressStyle == .indeterminate)

    let infoOnly = UpdatesSettingsFeature.State(
      updateState: .informationOnly(UpdateInfo(version: "3.0.0", isInformationOnly: true))
    )
    #expect(infoOnly.statusText == "Version 3.0.0 is available")
    #expect(infoOnly.detailAccessory == nil)
  }

  @Test
  func `formatVersion handles short, build, equal, and missing Info.plist keys`() {
    func makeClient(short: String?, build: String?) -> BundleClient {
      var client = BundleClient()
      client.main = { Bundle() }
      client.object = { _, key in
        if key == "CFBundleShortVersionString" { return short }
        if key == kCFBundleVersionKey as String { return build }
        return nil
      }
      return client
    }

    #expect(UpdatesSettingsFeature.State.formatVersion(bundleClient: makeClient(short: "1.2.3", build: "45")) == "1.2.3 (45)")
    #expect(UpdatesSettingsFeature.State.formatVersion(bundleClient: makeClient(short: "1.2.3", build: "1.2.3")) == "1.2.3")
    #expect(UpdatesSettingsFeature.State.formatVersion(bundleClient: makeClient(short: "1.2.3", build: nil)) == "1.2.3")
    #expect(UpdatesSettingsFeature.State.formatVersion(bundleClient: makeClient(short: nil, build: "45")) == "45")
    #expect(UpdatesSettingsFeature.State.formatVersion(bundleClient: makeClient(short: nil, build: nil)) == "Unknown")
  }

  @Test
  func `release notes popover opens when notes exist, closes on state reset, and falls back to infoURL`() async throws {
    let infoURL = try #require(URL(string: "https://example.com/changelog"))
    let infoWithNotes = UpdateInfo(
      version: "2.2.0",
      releaseNotes: "<p>Fixed bug</p>",
      infoURL: infoURL,
    )
    let infoURLOnly = UpdateInfo(
      version: "2.2.0",
      infoURL: infoURL,
    )

    let store = TestStore(initialState: UpdatesSettingsFeature.State(updateState: .available(infoWithNotes))) {
      UpdatesSettingsFeature()
    }

    #expect(
      store.state.detailAccessory
        == .popover(title: "Version 2.2.0", html: "<p>Fixed bug</p>", url: infoURL)
    )

    await store.send(.releaseNotesPopoverChanged(true)) {
      $0.isReleaseNotesPresented = true
    }

    await store.send(.updateStateChanged(.available(infoURLOnly), lastUpdateCheckDate: nil)) {
      $0.updateState = .available(infoURLOnly)
      $0.isReleaseNotesPresented = false
    }
    #expect(store.state.detailAccessory == .link(title: "Release Notes", url: infoURL))
  }
}
