import Dependencies
import DependenciesMacros
import Foundation

// MARK: - SparkleClient

@DependencyClient
public struct SparkleClient: Sendable {
  public var start: @MainActor @Sendable () -> Void
  public var state: @MainActor @Sendable () -> UpdateState = { .idle }
  public var updates: @MainActor @Sendable () -> AsyncStream<UpdateState> = {
    AsyncStream { $0.finish() }
  }

  public var checkForUpdates: @MainActor @Sendable () -> Void
  public var downloadAndInstall: @MainActor @Sendable () -> Void
  public var cancel: @MainActor @Sendable () -> Void
  public var installAndRelaunch: @MainActor @Sendable () -> Void
  public var lastUpdateCheckDate: @MainActor @Sendable () -> Date?
}

// MARK: DependencyKey

extension SparkleClient: DependencyKey {

  // MARK: Public

  public static let liveValue = Self(
    start: { controller.start() },
    state: { controller.state },
    updates: { controller.updates() },
    checkForUpdates: { controller.checkForUpdates() },
    downloadAndInstall: { controller.downloadAndInstall() },
    cancel: { controller.cancel() },
    installAndRelaunch: { controller.installAndRelaunch() },
    lastUpdateCheckDate: { controller.lastUpdateCheckDate() },
  )

  public static let testValue = Self()

  // MARK: Private

  @MainActor private static let controller = SparkleUpdateController()
}

extension DependencyValues {
  public var sparkleClient: SparkleClient {
    get { self[SparkleClient.self] }
    set { self[SparkleClient.self] = newValue }
  }
}
