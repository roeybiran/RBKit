import SwiftUI

public enum SettingsTableOrder<Item: Identifiable> {
  case none
  case automatic(Binding<[KeyPathComparator<Item>]>)
  case manual(onReorder: ([Item.ID], Int) -> Void)
}
