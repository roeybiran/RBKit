import SwiftUI

public struct AppChipsField: View {

  // MARK: Lifecycle

  public init(
    apps: [AppPickerItem],
    onAdd: @escaping () -> Void,
    onRemove: @escaping (AppPickerItem.ID) -> Void,
  ) {
    self.apps = apps
    self.onAdd = onAdd
    self.onRemove = onRemove
  }

  // MARK: Public

  public let apps: [AppPickerItem]
  public let onAdd: () -> Void
  public let onRemove: (AppPickerItem.ID) -> Void

  public var body: some View {
    ChipsField(
      items: apps,
      placeholder: "Add apps…",
      onRemove: { _, app in onRemove(app.id) },
    ) { app in
      Image(nsImage: app.image)
        .resizable()
        .frame(width: 14, height: 14)
      Text(app.title)
        .lineLimit(1)
    } trailingControl: {
      Button(action: onAdd) {
        Image(systemName: "plus.circle.fill")
          .foregroundStyle(.secondary)
      }
      .buttonStyle(.borderless)
      .help("Add Apps…")
    }
  }
}
