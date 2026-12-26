import AppKit
import Dependencies
import DependenciesMacros
import Foundation

// MARK: - AppWatcherClient

@DependencyClient
public struct AppWatcherClient: Sendable {
  public var events: @MainActor @Sendable () -> AsyncStream<AppWatcherEvent> = { AsyncStream { $0.finish() } }
}

extension AppWatcherClient {
  public static let liveValue = Self(events: { AppWatcher().events() })

}

extension DependencyValues {
  @DependencyEntry(liveValue: AppWatcherClient.liveValue)
  public var appWatcherClient = AppWatcherClient()
}
