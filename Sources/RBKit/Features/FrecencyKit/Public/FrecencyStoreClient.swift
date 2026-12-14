import Dependencies
import DependenciesMacros
import Foundation

// MARK: - FrecencyStoreClient

@DependencyClient
public struct FrecencyStoreClient<Key: FrecencyID>: Sendable {
  public var add: @Sendable (_ item: Key) -> Void
  public var score: @Sendable (_ forItem: Key) -> Double = { _ in 0 }
}

// MARK: DependencyKey

extension FrecencyStoreClient: DependencyKey {
  public static var liveValue: Self {
    let store = LockIsolated(FrecencyStore<Key>())
    return .init(
      add: { item in store.withValue { $0.add(item) } },
      score: { item in store.withValue { $0.score(for: item) } },
    )
  }

  public static var testValue: Self {
    .init()
  }
}
