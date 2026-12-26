import AppKit.NSSound
import Dependencies
import DependenciesMacros

// MARK: - SoundClient

@DependencyClient
public struct SoundClient: Sendable {
  public var beep: @Sendable () -> Void
}

extension SoundClient {
  public static let liveValue = Self(
    beep: { NSSound.beep() }
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: SoundClient.liveValue)
  public var soundClient = SoundClient()
}
