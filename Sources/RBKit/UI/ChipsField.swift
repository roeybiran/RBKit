import SwiftUI

// MARK: - ChipsField

public struct ChipsField<
  Item,
  ID: Hashable,
  ChipContent: View,
  Separator: View,
  TrailingControl: View,
>: View {

  // MARK: Lifecycle

  public init(
    items: [Item],
    id: KeyPath<Item, ID>,
    placeholder: String,
    onRemove: @escaping (Int, Item) -> Void,
    @ViewBuilder chipContent: @escaping (Item) -> ChipContent,
    @ViewBuilder separator: @escaping () -> Separator,
    @ViewBuilder trailingControl: @escaping () -> TrailingControl,
  ) {
    self.items = items
    self.id = id
    self.placeholder = placeholder
    self.onRemove = onRemove
    self.chipContent = chipContent
    self.separator = separator
    self.trailingControl = trailingControl
  }

  // MARK: Public

  public let items: [Item]
  public let id: KeyPath<Item, ID>
  public let placeholder: String
  public let onRemove: (Int, Item) -> Void
  @ViewBuilder public let chipContent: (Item) -> ChipContent
  @ViewBuilder public let separator: () -> Separator
  @ViewBuilder public let trailingControl: () -> TrailingControl

  public var body: some View {
    HStack(spacing: 4) {
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 4) {
          if items.isEmpty {
            Text(placeholder)
              .foregroundStyle(.tertiary)
              .padding(.horizontal, 4)
          } else {
            ForEach(indexedItems) { entry in
              if entry.index > 0 {
                separator()
              }
              HStack(spacing: 4) {
                chipContent(entry.item)
                Button {
                  onRemove(entry.index, entry.item)
                } label: {
                  Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
              }
              .padding(.horizontal, 6)
              .padding(.vertical, 2)
              .background(.quaternary, in: Capsule())
            }
          }
        }
        .padding(.vertical, 2)
      }

      trailingControl()
    }
    .padding(.horizontal, 6)
    .padding(.vertical, 3)
    .frame(minHeight: 24)
    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 5))
    .overlay(
      RoundedRectangle(cornerRadius: 5)
        .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
    )
  }

  // MARK: Private

  private struct IndexedItem: Identifiable {
    let id: ID
    let index: Int
    let item: Item
  }

  private var indexedItems: [IndexedItem] {
    items.enumerated().map { index, item in
      IndexedItem(id: item[keyPath: id], index: index, item: item)
    }
  }
}

extension ChipsField where Item: Identifiable, ID == Item.ID {
  public init(
    items: [Item],
    placeholder: String,
    onRemove: @escaping (Int, Item) -> Void,
    @ViewBuilder chipContent: @escaping (Item) -> ChipContent,
    @ViewBuilder separator: @escaping () -> Separator,
    @ViewBuilder trailingControl: @escaping () -> TrailingControl,
  ) {
    self.init(
      items: items,
      id: \.id,
      placeholder: placeholder,
      onRemove: onRemove,
      chipContent: chipContent,
      separator: separator,
      trailingControl: trailingControl,
    )
  }
}

extension ChipsField where Separator == EmptyView {
  public init(
    items: [Item],
    id: KeyPath<Item, ID>,
    placeholder: String,
    onRemove: @escaping (Int, Item) -> Void,
    @ViewBuilder chipContent: @escaping (Item) -> ChipContent,
    @ViewBuilder trailingControl: @escaping () -> TrailingControl,
  ) {
    self.init(
      items: items,
      id: id,
      placeholder: placeholder,
      onRemove: onRemove,
      chipContent: chipContent,
      separator: { EmptyView() },
      trailingControl: trailingControl,
    )
  }
}

extension ChipsField where Item: Identifiable, ID == Item.ID, Separator == EmptyView {
  public init(
    items: [Item],
    placeholder: String,
    onRemove: @escaping (Int, Item) -> Void,
    @ViewBuilder chipContent: @escaping (Item) -> ChipContent,
    @ViewBuilder trailingControl: @escaping () -> TrailingControl,
  ) {
    self.init(
      items: items,
      id: \.id,
      placeholder: placeholder,
      onRemove: onRemove,
      chipContent: chipContent,
      separator: { EmptyView() },
      trailingControl: trailingControl,
    )
  }
}
