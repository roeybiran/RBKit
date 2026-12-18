import SwiftUI

// MARK: - SettingsTable

public struct SettingsTable<
  Item: Identifiable & Equatable & Transferable & Sendable,
  Columns: TableColumnContent<Item, KeyPathComparator<Item>>,
>: View where Item.ID: Hashable & Sendable {

  // MARK: Lifecycle

  public init(
    _ items: some RandomAccessCollection<Item>,
    selection: Binding<Set<Item.ID>>,
    order: SettingsTableOrder<Item>,
    entityName: String,
    pluralEntityName: String,
    contentUnavailableImage: String,
    showsColumnHeaders: Bool = true,
    @TableColumnBuilder<Item, KeyPathComparator<Item>> columns: @escaping () -> Columns,
  ) {
    self.items = Array(items)
    self.selection = selection
    self.order = order
    self.entityName = entityName
    self.pluralEntityName = pluralEntityName
    self.contentUnavailableImage = contentUnavailableImage
    self.showsColumnHeaders = showsColumnHeaders
    self.columns = columns
  }

  // MARK: Public

  public var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Table(of: Item.self, selection: selection, sortOrder: sortOrderBinding) {
        columns()
      } rows: {
        if case .manual(let onReorder) = order {
          ForEach(items) { item in
            TableRow(item)
              .draggable(item)
          }
          .dropDestination(for: Item.self) { destination, dropped in
            let validIDs = Set(items.map(\.id))
            let ids = dropped.map(\.id).filter { validIDs.contains($0) }
            if !ids.isEmpty {
              onReorder(ids, destination)
            }
          }
        } else {
          ForEach(items) { item in
            TableRow(item)
          }
        }
      }
      .opacity(items.isEmpty ? 0 : 1)
      .tableStyle(.bordered)
      .tableColumnHeaders(showsColumnHeaders ? .automatic : .hidden)
      .contextMenu(forSelectionType: Item.ID.self) { selection in
        menuContent(for: selection, includeAdd: true)
      } primaryAction: { selection in
        if let onEditHandler, let id = selection.first {
          onEditHandler(id)
        }
      }
      .frame(minHeight: 150)
      .overlay {
        if items.isEmpty {
          ContentUnavailableView(
            "No \(pluralEntityName)",
            systemImage: contentUnavailableImage,
            description: emptyDescription.map(Text.init),
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .contentShape(.rect)
          .contextMenu {
            menuContent(for: [], includeAdd: true)
          }
          .transition(.opacity.animation(.easeInOut(duration: 0.2)))
        }
      }
      .border(Color(nsColor: .separatorColor), width: 1)

      if showsControlGroup {
        controlGroup
      }
    }
    .animation(.default, value: items)
    .onDeleteCommand {
      removeSelectedItems()
    }
  }

  public func onAdd(
    label: String? = nil,
    _ action: @escaping () -> Void,
  ) -> Self {
    var copy = self
    copy.addLabel = label ?? "Add \(entityName)…"
    copy.onAddHandler = action
    return copy
  }

  public func onRemove(
    label: String? = nil,
    _ action: @escaping (Set<Item.ID>) -> Void,
    undo: (([Item]) -> Void)? = nil,
  ) -> Self {
    var copy = self
    copy.deleteLabel = label ?? "Delete \(entityName)"
    copy.onRemoveHandler = action
    copy.onUndoRemoveHandler = undo
    return copy
  }

  public func onEdit(
    label: String = "Edit",
    _ action: @escaping (Item.ID) -> Void,
  ) -> Self {
    var copy = self
    copy.editLabel = label
    copy.onEditHandler = action
    return copy
  }

  public func onDuplicate(
    label: String = "Duplicate",
    _ action: @escaping (Item.ID) -> Void,
  ) -> Self {
    var copy = self
    copy.duplicateLabel = label
    copy.onDuplicateHandler = action
    return copy
  }

  public func actionMenu() -> Self {
    var copy = self
    copy.showsActionMenu = true
    return copy
  }

  public func menuItems(_ items: [SettingsTableMenuItem<Item.ID>]) -> Self {
    var copy = self
    copy.additionalMenuItems = items
    return copy
  }

  // MARK: Internal

  var addLabel = ""
  var editLabel = "Edit"
  var duplicateLabel = "Duplicate"
  var deleteLabel = ""

  var emptyDescription: String? {
    guard onAddHandler != nil else { return nil }
    return "To add a new \(entityName.lowercased()), click the + button."
  }

  var activeSelectedIDs: Set<Item.ID> {
    selection.wrappedValue.intersection(items.map(\.id))
  }

  var isSelectionEmpty: Bool {
    activeSelectedIDs.isEmpty
  }

  var hasSelectionlessMenuItems: Bool {
    additionalMenuItems.contains { !$0.requiresSelection }
  }

  var showsControlGroup: Bool {
    onAddHandler != nil || onRemoveHandler != nil || showsActionMenu
  }

  func stripEllipsis(_ label: String) -> String {
    if label.hasSuffix("…") {
      return String(label.dropLast())
    }
    if label.hasSuffix("...") {
      return String(label.dropLast(3))
    }
    return label
  }

  func performRemove(_ ids: Set<Item.ID>, undoManager: UndoManager?) {
    guard let onRemoveHandler else { return }
    let previous = items
    onRemoveHandler(ids)
    guard let onUndoRemoveHandler, let undoManager else { return }
    UndoManagerClient.undoManager(undoManager).registerUndo(
      actionName: stripEllipsis(deleteLabel),
      undo: { onUndoRemoveHandler(previous) },
      redo: { onRemoveHandler(ids) },
    )
  }

  // MARK: Private

  @Environment(\.undoManager) private var undoManager

  private let items: [Item]
  private let selection: Binding<Set<Item.ID>>
  private let order: SettingsTableOrder<Item>
  private let entityName: String
  private let pluralEntityName: String
  private let contentUnavailableImage: String
  private let showsColumnHeaders: Bool
  private let columns: () -> Columns
  private var onAddHandler: (() -> Void)?
  private var onRemoveHandler: ((Set<Item.ID>) -> Void)?
  private var onUndoRemoveHandler: (([Item]) -> Void)?
  private var onEditHandler: ((Item.ID) -> Void)?
  private var onDuplicateHandler: ((Item.ID) -> Void)?
  private var showsActionMenu = false
  private var additionalMenuItems = [SettingsTableMenuItem<Item.ID>]()

  private var sortOrderBinding: Binding<[KeyPathComparator<Item>]> {
    if case .automatic(let binding) = order {
      return binding
    }
    return .constant([])
  }

  private var controlGroup: some View {
    ControlGroup {
      if let onAddHandler {
        Button(action: onAddHandler) {
          Image(systemName: "plus")
        }
        .help(stripEllipsis(addLabel))
      }

      if onRemoveHandler != nil {
        Button(action: removeSelectedItems) {
          Image(systemName: "minus")
        }
        .disabled(isSelectionEmpty)
        .help(stripEllipsis(deleteLabel))
      }

      if showsActionMenu {
        Menu {
          actionMenuContent(for: activeSelectedIDs)
        } label: {
          Image(systemName: "ellipsis.circle")
        }
        .menuIndicator(.hidden)
        .help("Actions")
      }
    }
    .buttonStyle(.borderless)
    .fixedSize()
  }

  @ViewBuilder
  private func actionMenuContent(for selection: Set<Item.ID>) -> some View {
    let singleID = selection.count == 1 ? selection.first : nil
    let hasSingleActions = onEditHandler != nil || onDuplicateHandler != nil
    let hasBaseActions = hasSingleActions || onRemoveHandler != nil

    if let onEditHandler {
      Button(editLabel) {
        if let id = singleID {
          onEditHandler(id)
        }
      }
      .disabled(singleID == nil)
    }
    if let onDuplicateHandler {
      Button(duplicateLabel) {
        if let id = singleID {
          onDuplicateHandler(id)
        }
      }
      .disabled(singleID == nil)
    }
    if hasSingleActions, onRemoveHandler != nil {
      Divider()
    }
    if onRemoveHandler != nil {
      Button(deleteLabel, role: .destructive) {
        performRemove(selection, undoManager: undoManager)
      }
      .disabled(selection.isEmpty)
    }
    if !additionalMenuItems.isEmpty {
      if hasBaseActions {
        Divider()
      }
      ForEach(Array(additionalMenuItems.enumerated()), id: \.offset) { _, item in
        Button(item.title) {
          item.action(selection)
        }
        .disabled(item.requiresSelection && selection.isEmpty)
      }
    }
  }

  @ViewBuilder
  private func menuContent(for selection: Set<Item.ID>, includeAdd: Bool) -> some View {
    let extraItems = additionalMenuItems.filter { !selection.isEmpty || !$0.requiresSelection }

    if selection.isEmpty {
      let hasAdd = includeAdd && onAddHandler != nil
      if hasAdd, let onAddHandler {
        Button(addLabel, action: onAddHandler)
      }
      if !extraItems.isEmpty {
        if hasAdd {
          Divider()
        }
        ForEach(Array(extraItems.enumerated()), id: \.offset) { _, item in
          Button(item.title) {
            item.action(selection)
          }
        }
      }
    } else {
      let singleID = selection.count == 1 ? selection.first : nil
      let hasSingleActions = singleID != nil && (onEditHandler != nil || onDuplicateHandler != nil)
      let hasBaseActions = hasSingleActions || onRemoveHandler != nil

      if let id = singleID, let onEditHandler {
        Button(editLabel) {
          onEditHandler(id)
        }
      }
      if let id = singleID, let onDuplicateHandler {
        Button(duplicateLabel) {
          onDuplicateHandler(id)
        }
      }
      if hasSingleActions, onRemoveHandler != nil {
        Divider()
      }
      if onRemoveHandler != nil {
        Button(deleteLabel, role: .destructive) {
          performRemove(selection, undoManager: undoManager)
        }
      }
      if !extraItems.isEmpty {
        if hasBaseActions {
          Divider()
        }
        ForEach(Array(extraItems.enumerated()), id: \.offset) { _, item in
          Button(item.title) {
            item.action(selection)
          }
        }
      }
    }
  }

  private func removeSelectedItems() {
    guard onRemoveHandler != nil else { return }
    let activeIDs = activeSelectedIDs
    if !activeIDs.isEmpty {
      performRemove(activeIDs, undoManager: undoManager)
    }
  }

}

// MARK: - PreviewEntry

private struct PreviewEntry: Identifiable, Equatable, Codable, Transferable, Sendable {
  static var transferRepresentation: some TransferRepresentation {
    CodableRepresentation(contentType: .json)
  }

  let id: String
  var name: String
  var detail: String
}

#Preview("Multi-Column Sortable") {
  @Previewable @State var items = [
    PreviewEntry(id: "1", name: "Safari", detail: "Exclude"),
    PreviewEntry(id: "2", name: "Xcode", detail: "Tuck"),
  ]
  @Previewable @State var selection = Set<String>()
  @Previewable @State var sortOrder = [KeyPathComparator(\PreviewEntry.name)]

  SettingsTable(
    items,
    selection: $selection,
    order: .automatic($sortOrder),
    entityName: "Rule",
    pluralEntityName: "Rules",
    contentUnavailableImage: "scroll",
  ) {
    TableColumn("App", value: \.name)
    TableColumn("Rule", value: \.detail)
  }
  .onAdd { }
  .onRemove { ids in items.removeAll { ids.contains($0.id) } }
  .onEdit { _ in }
  .onDuplicate { _ in }
  .frame(width: 450, height: 280)
  .padding()
}

#Preview("Empty State") {
  @Previewable @State var selection = Set<String>()

  SettingsTable(
    [PreviewEntry](),
    selection: $selection,
    order: .manual { _, _ in },
    entityName: "Item",
    pluralEntityName: "Items",
    contentUnavailableImage: "tray",
    showsColumnHeaders: false,
  ) {
    TableColumn("", value: \PreviewEntry.name)
  }
  .onAdd { }
  .frame(width: 400, height: 260)
  .padding()
}
