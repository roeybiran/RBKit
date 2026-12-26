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

// MARK: DependencyKey

extension NSHapticFeedbackClient: DependencyKey {
  public static let liveValue = Self(
    perform: { pattern, performanceTime in
      NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: performanceTime)
    }
  )
  public static let testValue = Self()
}

extension DependencyValues {
  public var nsHapticFeedbackClient: NSHapticFeedbackClient {
    get { self[NSHapticFeedbackClient.self] }
    set { self[NSHapticFeedbackClient.self] = newValue }
  }
}
