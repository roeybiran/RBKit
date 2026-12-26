import Dependencies
import DependenciesMacros

// MARK: - RandomNumberClient

@DependencyClient
public struct RandomNumberClient: Sendable {
  public var generate: @Sendable (_ range: Range<Double>) -> Double = { _ in .zero }
}

extension RandomNumberClient {
  public static let liveValue = Self(
    generate: Double.random(in:)
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: RandomNumberClient.liveValue)
  public var randomNumberClient = RandomNumberClient()
}
