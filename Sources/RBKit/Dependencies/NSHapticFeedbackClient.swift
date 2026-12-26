import AppKit
import Dependencies
import DependenciesMacros

// MARK: - NSHapticFeedbackClient

@DependencyClient
public struct NSHapticFeedbackClient: Sendable {
  public var perform:
    @Sendable @MainActor (
      _ pattern: NSHapticFeedbackManager.FeedbackPattern,
      _ performanceTime: NSHapticFeedbackManager.PerformanceTime,
    ) -> Void
}

extension NSHapticFeedbackClient {
  public static let liveValue = Self(
    perform: { pattern, performanceTime in
      NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: performanceTime)
    }
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: NSHapticFeedbackClient.liveValue)
  public var nsHapticFeedbackClient = NSHapticFeedbackClient()
}
