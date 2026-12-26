import Dependencies
import DependenciesMacros
import TelemetryDeck

// MARK: - TelemetryDeckClient

struct TelemetryDeckClient: Sendable {
  var terminate: @MainActor @Sendable () -> Void = { }
  var initialize: @MainActor @Sendable (TelemetryDeck.Config) -> Void = { _ in }
  var signal: @MainActor @Sendable (String) -> Void = { _ in }
}

extension TelemetryDeckClient {
  static let liveValue = Self(
    terminate: {
      TelemetryDeck.terminate()
    },
    initialize: { config in
      TelemetryDeck.initialize(config: config)
    },
    signal: {
      TelemetryDeck.signal($0)
    },
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: TelemetryDeckClient.liveValue)
  var telemetryDeckClient = TelemetryDeckClient()
}
