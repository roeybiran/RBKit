import Foundation

public struct SettingsTableSection<Item: Identifiable & Equatable & Sendable>: Identifiable, Equatable, Sendable {
  public init(
    id: String? = nil,
    title: String,
    items: some RandomAccessCollection<Item>,
  ) {
    self.id = id ?? title
    self.title = title
    self.items = Array(items)
  }

  public let id: String
  public let title: String
  public let items: [Item]
}
