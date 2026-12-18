import Foundation

public struct Acknowledgement: Sendable, Equatable, Hashable {

  public init(name: String, url: URL) {
    self.name = name
    self.url = url
  }

  public let name: String
  public let url: URL
}
