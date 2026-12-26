import Dependencies
import DependenciesMacros
import Foundation

// MARK: - DataClient

@DependencyClient
public struct DataClient: Sendable {
  public var contentsOfURL: @Sendable (_ url: URL) throws -> Data
}

extension DataClient {
  public static let liveValue = Self(
    contentsOfURL: { try Data(contentsOf: $0) }
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: DataClient.liveValue)
  public var dataClient = DataClient()
}
