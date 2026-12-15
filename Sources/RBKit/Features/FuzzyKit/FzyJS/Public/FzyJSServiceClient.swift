import Dependencies
import DependenciesMacros

// MARK: - FzyJSServiceClient

@DependencyClient
public struct FzyJSServiceClient: Sendable {
  public var score: @Sendable @MainActor (_ filter: String, _ candidate: String) -> Double? = { _, _ in nil }
  public var ranges: @Sendable @MainActor (_ filter: String, _ candidate: String) -> [Range<String.Index>] = { _, _ in [] }
}

// MARK: DependencyKey

extension FzyJSServiceClient: DependencyKey {

  // MARK: Public

  public static let liveValue = Self(
    score: { filter, candidate in
      fzyJSService.score(filter, candidate)
    },
    ranges: { filter, candidate in
      fzyJSService.ranges(filter, candidate)
    },
  )

  public static let testValue = Self()

  // MARK: Internal

  @MainActor static let fzyJSService = FzyJSService()

}

extension DependencyValues {
  public var fzyJSServiceClient: FzyJSServiceClient {
    get { self[FzyJSServiceClient.self] }
    set { self[FzyJSServiceClient.self] = newValue }
  }
}
