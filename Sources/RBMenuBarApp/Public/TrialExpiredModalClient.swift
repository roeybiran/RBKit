import Dependencies
import DependenciesMacros

// MARK: - TrialExpiredModalClient

@available(*, deprecated, message: "Use TrialExpiredText to present a custom trial-expired UI instead.")
@DependencyClient
public struct TrialExpiredModalClient: Sendable {
  public var present: @MainActor @Sendable () -> Void
}

// MARK: TestDependencyKey

@available(*, deprecated, message: "Use TrialExpiredText to present a custom trial-expired UI instead.")
extension TrialExpiredModalClient: TestDependencyKey {
  public static let testValue = Self()
}

extension DependencyValues {
  @available(*, deprecated, message: "Use TrialExpiredText to present a custom trial-expired UI instead.")
  public var trialExpiredModalClient: TrialExpiredModalClient {
    get { self[TrialExpiredModalClient.self] }
    set { self[TrialExpiredModalClient.self] = newValue }
  }
}
