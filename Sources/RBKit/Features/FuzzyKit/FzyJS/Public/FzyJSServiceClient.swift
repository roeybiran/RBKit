import Dependencies
import DependenciesMacros

// MARK: - FzyJSServiceClient

@DependencyClient
public struct FzyJSServiceClient: Sendable {
  public var score: @Sendable @MainActor (_ filter: String, _ candidate: String) -> Double? = { _, _ in nil }
  public var ranges: @Sendable @MainActor (_ filter: String, _ candidate: String) -> [Range<String.Index>] = { _, _ in [] }
}

extension FzyJSServiceClient {

  // MARK: Public

  public static let liveValue = Self(
    score: { filter, candidate in
      fzyJSService.score(filter, candidate)
    },
    ranges: { filter, candidate in
      fzyJSService.ranges(filter, candidate)
    },
  )

  // MARK: Internal

  @MainActor static let fzyJSService = FzyJSService()

}

extension DependencyValues {
  @DependencyEntry(liveValue: FzyJSServiceClient.liveValue)
  public var fzyJSServiceClient = FzyJSServiceClient()
}
