import Dependencies
import DependenciesMacros
import TelemetryDeck

// MARK: - TelemetryDeckClient

@DependencyClient
struct TelemetryDeckClient: Sendable {
  var terminate: @MainActor @Sendable () -> Void = { }
  var initialize: @MainActor @Sendable (_ config: TelemetryDeck.Config) -> Void = { _ in }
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
}

extension DependencyValues {
  @DependencyEntry(liveValue: TelemetryDeckClient.liveValue)
  var telemetryDeckClient = TelemetryDeckClient()
}
