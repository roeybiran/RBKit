import Dependencies
import DependenciesMacros
import RBKit

// MARK: - OnboardingClient

@DependencyClient
nonisolated public struct OnboardingClient: Sendable {
  public var getIsOnboarded: @Sendable () -> Bool = { false }
  public var setIsOnboarded: @Sendable () -> Void
}

nonisolated extension OnboardingClient {
  public static let liveValue: Self = {
    @Dependency(\.userDefaultsClient) var userDefaultsClient
    return Self(
      getIsOnboarded: { userDefaultsClient.bool(forKey: .DID_ONBOARD) },
      setIsOnboarded: { userDefaultsClient.setBool(value: true, forKey: .DID_ONBOARD) },
    )
  }()

}

nonisolated extension DependencyValues {
  @DependencyEntry(liveValue: OnboardingClient.liveValue)
  public var onboardingClient = OnboardingClient()
}
