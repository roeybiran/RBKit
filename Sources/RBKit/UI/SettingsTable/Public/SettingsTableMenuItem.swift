import Foundation

public struct SettingsTableMenuItem<ItemID: Hashable & Sendable> {
  public init(
    _ title: String,
    requiresSelection: Bool = true,
    action: @escaping (Set<ItemID>) -> Void,
  ) {
    self.title = title
    self.requiresSelection = requiresSelection
    self.action = action
  }

  public let title: String
  public let requiresSelection: Bool
  public let action: (Set<ItemID>) -> Void
}
