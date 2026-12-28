import Dependencies
import DependenciesMacros
import RBKit

// MARK: - AnalyticsServiceClient

@DependencyClient
public struct AnalyticsServiceClient: Sendable {
  public var start: @MainActor @Sendable (_ appID: String) -> Void = { _ in }
  public var getIsEnabled: @MainActor @Sendable () -> Bool = { false }
  public var setIsEnabled: @MainActor @Sendable (_ isEnabled: Bool) -> Void = { _ in }
  public var signal: @MainActor @Sendable (_ event: AnalyticsEvent) -> Void = { _ in }
}

extension AnalyticsServiceClient {
  public static let liveValue = Self(
    start: { appID in
      AnalyticsService(appID: appID).start()
    },
    getIsEnabled: {
      AnalyticsService().isEnabled
    },
    setIsEnabled: {
      AnalyticsService().isEnabled = $0
    },
    signal: {
      AnalyticsService().signal($0)
    },
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: AnalyticsServiceClient.liveValue)
  public var analyticsServiceClient = AnalyticsServiceClient()
}
