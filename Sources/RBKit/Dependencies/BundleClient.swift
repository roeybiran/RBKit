import Dependencies
import DependenciesMacros
import Foundation

// MARK: - BundleClient

@DependencyClient
public struct BundleClient: Sendable {
  public var main: @Sendable () -> Bundle = { Bundle() }
  public var initWithURL: @Sendable (_ url: URL) -> Bundle?
  public var initWithPath: @Sendable (_ path: String) -> Bundle?
  public var bundleIdentifier: @Sendable (_ bundle: Bundle) -> String?
  public var infoDictionary: @Sendable (_ bundle: Bundle) -> [String: Any]?
  public var object: @Sendable (_ inBundle: Bundle, _ forInfoDictionaryKey: String) -> Any?
}

extension BundleClient {
  public static let liveValue = Self(
    main: { .main },
    initWithURL: Bundle.init(url:),
    initWithPath: Bundle.init(path:),
    bundleIdentifier: { $0.bundleIdentifier },
    infoDictionary: { $0.infoDictionary },
    object: { $0.object(forInfoDictionaryKey: $1) },
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: BundleClient.liveValue)
  public var bundleClient = BundleClient()
}
