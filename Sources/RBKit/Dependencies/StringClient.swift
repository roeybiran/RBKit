import Dependencies
import DependenciesMacros
import Foundation

// MARK: - StringClient

@DependencyClient
public struct StringClient: Sendable {
  public var contentsOf: @Sendable (_ url: URL, _ encoding: String.Encoding) throws -> String
}

extension StringClient {
  public static let liveValue = Self(
    contentsOf: { url, encoding in
      try String(contentsOf: url, encoding: encoding)
    }
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: StringClient.liveValue)
  public var stringClient = StringClient()
}
