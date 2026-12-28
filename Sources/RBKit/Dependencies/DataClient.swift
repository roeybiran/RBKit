import Dependencies
import DependenciesMacros
import Foundation

// MARK: - DataClient

@DependencyClient
public struct DataClient: Sendable {
  public var contentsOfURL: @Sendable (_ url: URL, _ options: Data.ReadingOptions) throws -> Data
}

extension DataClient {
  public static let liveValue = Self(
    contentsOfURL: Data.init(contentsOf:options:)
  )

  public func contentsOfURL(url: URL) throws -> Data {
    try contentsOfURL(url: url, options: [])
  }
}

extension DependencyValues {
  @DependencyEntry(liveValue: DataClient.liveValue)
  public var dataClient = DataClient()
}
