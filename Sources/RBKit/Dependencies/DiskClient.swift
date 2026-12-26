import Dependencies
import DependenciesMacros
import Foundation

// MARK: - DiskClient

@DependencyClient
public struct DiskClient: Sendable {
  public var read: @Sendable (_ sourceURL: URL) throws -> Data
  public var write:
    @Sendable (_ data: Data, _ destinationURL: URL, _ options: Data.WritingOptions) throws -> Void
}

extension DiskClient {
  public static let liveValue = Self(
    read: { try Data(contentsOf: $0) },
    write: { data, destinationURL, options in try data.write(to: destinationURL, options: options) },
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: DiskClient.liveValue)
  public var diskClient = DiskClient()
}
