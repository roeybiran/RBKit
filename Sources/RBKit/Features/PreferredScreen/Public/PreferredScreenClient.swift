import Dependencies
import DependenciesMacros
import Foundation

// MARK: - PreferredScreenClient

@DependencyClient
public struct PreferredScreenClient: Sendable {
  public var start: @MainActor @Sendable () -> Void
  public var preferredScreen: @MainActor @Sendable () -> Screen?
}

extension PreferredScreenClient {

  // MARK: Public

  public static var liveValue: Self {
    Self(
      start: { manager.start() },
      preferredScreen: { manager.getPreferredScreen() },
    )
  }

  // MARK: Private

  @MainActor private static let manager = PreferredScreenManager()
}

extension DependencyValues {
  @DependencyEntry(liveValue: PreferredScreenClient.liveValue)
  public var preferredScreenClient = PreferredScreenClient()
}
