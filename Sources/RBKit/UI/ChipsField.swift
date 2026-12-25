import SwiftUI

// MARK: - ChipsField

public struct ChipsField<
  Item,
  ChipContent: View,
  Separator: View,
  TrailingControl: View,
>: View {

  // MARK: Lifecycle

  public init(
    items: [Item],
    placeholder: String,
    onRemove: @escaping (Int, Item) -> Void,
    @ViewBuilder chipContent: @escaping (Item) -> ChipContent,
    @ViewBuilder separator: @escaping () -> Separator,
    @ViewBuilder trailingControl: @escaping () -> TrailingControl,
  ) {
    self.items = items
    self.placeholder = placeholder
    self.onRemove = onRemove
    self.chipContent = chipContent
    self.separator = separator
    self.trailingControl = trailingControl
  }

  // MARK: Public

  public let items: [Item]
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
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
              if index > 0 {
                separator()
              }
              HStack(spacing: 4) {
                chipContent(item)
                Button {
                  onRemove(index, item)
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
}

extension ChipsField where Separator == EmptyView {
  public init(
    items: [Item],
    placeholder: String,
    onRemove: @escaping (Int, Item) -> Void,
    @ViewBuilder chipContent: @escaping (Item) -> ChipContent,
    @ViewBuilder trailingControl: @escaping () -> TrailingControl,
  ) {
    self.init(
      items: items,
      placeholder: placeholder,
      onRemove: onRemove,
      chipContent: chipContent,
      separator: { EmptyView() },
      trailingControl: trailingControl,
    )
  }
}
