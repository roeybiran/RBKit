import Dependencies
import DependenciesMacros
import TelemetryDeck

// MARK: - TelemetryDeckClient

struct TelemetryDeckClient: Sendable {
  var terminate: @MainActor @Sendable () -> Void = { }
  var initialize: @MainActor @Sendable (TelemetryDeck.Config) -> Void = { _ in }
  var signal: @MainActor @Sendable (
    _ eventName: String,
    _ parameters: [String: String],
    _ floatValue: Double?,
    _ customUserID: String?,
  ) -> Void = { _, _, _, _ in }
}

extension TelemetryDeckClient {
  static let liveValue = Self(
    terminate: TelemetryDeck.terminate,
    initialize: TelemetryDeck.initialize(config:),
    signal: TelemetryDeck.signal(_:parameters:floatValue:customUserID:),
  )

  @MainActor
  func signal(_ eventName: String) {
    signal(eventName, [:], nil, nil)
  }
}

extension DependencyValues {
  @DependencyEntry(liveValue: TelemetryDeckClient.liveValue)
  var telemetryDeckClient = TelemetryDeckClient()
}
