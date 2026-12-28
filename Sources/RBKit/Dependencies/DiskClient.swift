import Dependencies
import DependenciesMacros
import Foundation

// MARK: - DiskClient

@DependencyClient
public struct DiskClient: Sendable {
  public var read: @Sendable (_ sourceURL: URL, _ options: Data.ReadingOptions) throws -> Data
  public var write:
    @Sendable (_ data: Data, _ destinationURL: URL, _ options: Data.WritingOptions) throws -> Void
}

extension DiskClient {
  public static let liveValue = Self(
    read: Data.init(contentsOf:options:),
    write: { data, destinationURL, options in try data.write(to: destinationURL, options: options) },
  )

  public func read(sourceURL: URL) throws -> Data {
    try read(sourceURL: sourceURL, options: [])
  }
}

extension DependencyValues {
  @DependencyEntry(liveValue: DiskClient.liveValue)
  public var diskClient = DiskClient()
}
