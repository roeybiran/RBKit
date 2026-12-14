import Dependencies
import DependenciesMacros

// MARK: - TrialExpiredModalClient

@DependencyClient
public struct TrialExpiredModalClient: Sendable {
  public var present: @MainActor @Sendable () -> Void
}

// MARK: TestDependencyKey

extension TrialExpiredModalClient: TestDependencyKey {
  public static let testValue = Self()
}

extension DependencyValues {
  public var trialExpiredModal: TrialExpiredModalClient {
    get { self[TrialExpiredModalClient.self] }
    set { self[TrialExpiredModalClient.self] = newValue }
  }
}
