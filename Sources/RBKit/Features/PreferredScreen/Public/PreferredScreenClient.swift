import Dependencies
import DependenciesMacros
import Foundation

// MARK: - PreferredScreenClient

@DependencyClient
public struct PreferredScreenClient: Sendable {
  public var start: @MainActor @Sendable () -> Void
  public var preferredScreen: @MainActor @Sendable () -> Screen?
}

// MARK: DependencyKey

extension PreferredScreenClient: DependencyKey {

  // MARK: Public

  public static let liveValue = Self(
    start: { manager.start() },
    preferredScreen: { manager.getPreferredScreen() },
  )

  public static let testValue = Self()

  // MARK: Private

  @MainActor private static let manager = PreferredScreenManager()
}

extension DependencyValues {
  public var preferredScreenClient: PreferredScreenClient {
    get { self[PreferredScreenClient.self] }
    set { self[PreferredScreenClient.self] = newValue }
  }
}
