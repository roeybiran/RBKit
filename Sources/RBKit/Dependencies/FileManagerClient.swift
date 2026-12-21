import Dependencies
import DependenciesMacros
import Foundation

// MARK: - FileManagerClient

@DependencyClient
public struct FileManagerClient: Sendable {
  public var url: @Sendable (
    _ directory: FileManager.SearchPathDirectory,
    _ domain: FileManager.SearchPathDomainMask,
    _ appropriateFor: URL?,
    _ create: Bool,
  ) throws -> URL

  public var urls:
    @Sendable (
      _ directory: FileManager.SearchPathDirectory,
      _ domainMask: FileManager.SearchPathDomainMask,
    ) -> [URL] = { _, _ in [] }

  public var contentsOfDirectory:
    @Sendable (
      _ url: URL,
      _ keys: [URLResourceKey]?,
      _ options: FileManager.DirectoryEnumerationOptions,
    ) throws -> [URL]

  public var enumerator:
    @Sendable (
      _ url: URL,
      _ resourceKeys: [URLResourceKey]?,
      _ options: FileManager.DirectoryEnumerationOptions,
      _ errorHandler: (
        (
          URL,
          Error,
        ) -> Bool
      )?,
    ) -> FileManager.DirectoryEnumerator?

  public var createDirectory:
    @Sendable (
      _ atURL: URL,
      _ withIntermediateDirectories: Bool,
      _ attributes: [FileAttributeKey: Any]?,
    ) throws -> Void

  public var setAttributes:
    @Sendable (
      _ attributes: [FileAttributeKey: Any],
      _ ofItemAtPath: String,
    ) throws -> Void

  public var fileExists:
    @Sendable (
      _ atPath: String
    ) -> Bool = { _ in false }

  public var displayName:
    @Sendable (
      _ atPath: String
    ) -> String = { _ in "" }

  public var homeDirectoryForCurrentUser: @Sendable () -> URL = { URL(fileURLWithPath: "/") }

  public var moveItem: @Sendable (_ at: URL, _ to: URL) throws -> Void

  public var copyItem: @Sendable (_ at: URL, _ to: URL) throws -> Void
}

// MARK: DependencyKey

extension FileManagerClient: DependencyKey {
  public static let liveValue = Self(
    url: { try FileManager.default.url(for: $0, in: $1, appropriateFor: $2, create: $3) },
    urls: { FileManager.default.urls(for: $0, in: $1) },
    contentsOfDirectory: { try FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: $1, options: $2) },
    enumerator: { FileManager.default.enumerator(at: $0, includingPropertiesForKeys: $1, options: $2, errorHandler: $3) },
    createDirectory: { try FileManager.default.createDirectory(at: $0, withIntermediateDirectories: $1, attributes: $2) },
    setAttributes: { try FileManager.default.setAttributes($0, ofItemAtPath: $1) },
    fileExists: { FileManager.default.fileExists(atPath: $0) },
    displayName: { FileManager.default.displayName(atPath: $0) },
    homeDirectoryForCurrentUser: { FileManager.default.homeDirectoryForCurrentUser },
    moveItem: { try FileManager.default.moveItem(at: $0, to: $1) },
    copyItem: { try FileManager.default.copyItem(at: $0, to: $1) },
  )
  public static let testValue = Self()
}

extension DependencyValues {
  public var fileManagerClient: FileManagerClient {
    get { self[FileManagerClient.self] }
    set { self[FileManagerClient.self] = newValue }
  }
}
