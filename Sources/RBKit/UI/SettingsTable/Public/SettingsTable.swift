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
    order: SettingsTableOrder<Item> = .none,
    entityName: String,
    pluralEntityName: String,
    contentUnavailableImage: String,
    showsColumnHeaders: Bool = true,
    alternatingRowBackgrounds: Bool = true,
    @TableColumnBuilder<Item, KeyPathComparator<Item>> columns: @escaping () -> Columns,
  ) {
    self.items = Array(items)
    sections = nil
    self.selection = selection
    self.order = order
    self.entityName = entityName
    self.pluralEntityName = pluralEntityName
    self.contentUnavailableImage = contentUnavailableImage
    self.showsColumnHeaders = showsColumnHeaders
    self.alternatingRowBackgrounds = alternatingRowBackgrounds
    self.columns = columns
  }

  public init(
    sections: [SettingsTableSection<Item>],
    selection: Binding<Set<Item.ID>>,
    order: SettingsTableOrder<Item> = .none,
    entityName: String,
    pluralEntityName: String,
    contentUnavailableImage: String,
    showsColumnHeaders: Bool = true,
    alternatingRowBackgrounds: Bool = true,
    @TableColumnBuilder<Item, KeyPathComparator<Item>> columns: @escaping () -> Columns,
  ) {
    self.sections = sections
    items = sections.flatMap(\.items)
    self.selection = selection
    self.order = order
    self.entityName = entityName
    self.pluralEntityName = pluralEntityName
    self.contentUnavailableImage = contentUnavailableImage
    self.showsColumnHeaders = showsColumnHeaders
    self.alternatingRowBackgrounds = alternatingRowBackgrounds
    self.columns = columns
  }

  // MARK: Public

  public var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Table(of: Item.self, selection: selection, sortOrder: sortOrderBinding) {
        columns()
      } rows: {
        if let sections {
          ForEach(sections) { section in
            Section(section.title) {
              ForEach(section.items) { item in
                TableRow(item)
              }
            }
          }
        } else if case .manual(let onReorder) = order {
          ForEach(items) { item in
            TableRow(item)
              .draggable(item)
          }
          .dropDestination(for: Item.self) { destination, dropped in
            let validIDs = Set(items.map(\.id))
            let ids = dropped.map(\.id).filter { validIDs.contains($0) }
            if !ids.isEmpty {
              undoCoordinator.pendingActionName = "Reorder \(pluralEntityName)"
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
      .alternatingRowBackgrounds(alternatingRowBackgrounds ? .enabled : .disabled)
      .tableColumnHeaders(showsColumnHeaders ? .automatic : .hidden)
      .contextMenu(forSelectionType: Item.ID.self) { selection in
        menuContent(for: selection, includeAdd: true)
      } primaryAction: { selection in
        if let onEditHandler, let id = selection.first, canEdit(id) {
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
    .onChange(of: items) { oldValue, newValue in
      handleItemsChange(from: oldValue, to: newValue, undoManager: undoManager)
    }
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
    isEnabled: @escaping (Item) -> Bool = { _ in true },
    _ action: @escaping (Set<Item.ID>) -> Void,
    undo: (([Item]) -> Void)? = nil,
  ) -> Self {
    var copy = self
    copy.deleteLabel = label ?? "Delete \(entityName)"
    copy.isRemoveEnabled = isEnabled
    copy.onRemoveHandler = action
    if let undo {
      copy.onUndoHandler = undo
    }
    return copy
  }

  public func onUndo(_ restore: @escaping ([Item]) -> Void) -> Self {
    var copy = self
    copy.onUndoHandler = restore
    return copy
  }

  public func onEdit(
    label: String = "Edit",
    isEnabled: @escaping (Item) -> Bool = { _ in true },
    _ action: @escaping (Item.ID) -> Void,
  ) -> Self {
    var copy = self
    copy.editLabel = label
    copy.isEditEnabled = isEnabled
    copy.onEditHandler = action
    return copy
  }

  public func onDuplicate(
    label: String = "Duplicate",
    isEnabled: @escaping (Item) -> Bool = { _ in true },
    _ action: @escaping (Item.ID) -> Void,
  ) -> Self {
    var copy = self
    copy.duplicateLabel = label
    copy.isDuplicateEnabled = isEnabled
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

  func performRemove(
    _ ids: Set<Item.ID>,
    undoManager: UndoManager?,
    coordinator: SettingsTableUndoCoordinator<Item>? = nil,
  ) {
    guard let onRemoveHandler else { return }
    let previous = items
    let expectedAfterRemove = items.filter { !ids.contains($0.id) }
    onRemoveHandler(ids)
    guard let onUndoHandler, let undoManager else { return }
    let coordinator = coordinator ?? undoCoordinator
    coordinator.skipNextChangeMatching = expectedAfterRemove
    UndoManagerClient.undoManager(undoManager).registerUndo(
      actionName: stripEllipsis(deleteLabel),
      undo: {
        coordinator.skipNextChangeMatching = previous
        onUndoHandler(previous)
      },
      redo: {
        coordinator.skipNextChangeMatching = expectedAfterRemove
        onRemoveHandler(ids)
      },
    )
  }

  func handleItemsChange(
    from oldValue: [Item],
    to newValue: [Item],
    undoManager: UndoManager?,
    coordinator: SettingsTableUndoCoordinator<Item>? = nil,
  ) {
    guard oldValue != newValue else { return }
    let coordinator = coordinator ?? undoCoordinator
    if let expected = coordinator.skipNextChangeMatching {
      coordinator.skipNextChangeMatching = nil
      if matchesExpectedItems(newValue, expected) {
        return
      }
    }
    if isSortOrderOnlyChange(from: oldValue, to: newValue) {
      return
    }
    guard let onUndoHandler, let undoManager else { return }
    let actionName = coordinator.takePendingActionName() ?? inferredActionName(from: oldValue, to: newValue)
    UndoManagerClient.undoManager(undoManager).registerUndo(
      actionName: actionName,
      undo: {
        coordinator.skipNextChangeMatching = oldValue
        onUndoHandler(oldValue)
      },
      redo: {
        coordinator.skipNextChangeMatching = newValue
        onUndoHandler(newValue)
      },
    )
  }

  // MARK: Private

  @Environment(\.undoManager) private var undoManager
  @State private var undoCoordinator = SettingsTableUndoCoordinator<Item>()

  private let items: [Item]
  private let sections: [SettingsTableSection<Item>]?
  private let selection: Binding<Set<Item.ID>>
  private let order: SettingsTableOrder<Item>
  private let entityName: String
  private let pluralEntityName: String
  private let contentUnavailableImage: String
  private let showsColumnHeaders: Bool
  private let alternatingRowBackgrounds: Bool
  private let columns: () -> Columns
  private var onAddHandler: (() -> Void)?
  private var onRemoveHandler: ((Set<Item.ID>) -> Void)?
  private var onUndoHandler: (([Item]) -> Void)?
  private var onEditHandler: ((Item.ID) -> Void)?
  private var onDuplicateHandler: ((Item.ID) -> Void)?
  private var isRemoveEnabled: (Item) -> Bool = { _ in true }
  private var isEditEnabled: (Item) -> Bool = { _ in true }
  private var isDuplicateEnabled: (Item) -> Bool = { _ in true }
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
        .disabled(removableIDs(from: activeSelectedIDs).isEmpty)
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

  private func item(for id: Item.ID) -> Item? {
    items.first { $0.id == id }
  }

  private func canRemove(_ id: Item.ID) -> Bool {
    item(for: id).map(isRemoveEnabled) ?? false
  }

  private func canEdit(_ id: Item.ID) -> Bool {
    item(for: id).map(isEditEnabled) ?? false
  }

  private func canDuplicate(_ id: Item.ID) -> Bool {
    item(for: id).map(isDuplicateEnabled) ?? false
  }

  private func removableIDs(from selection: Set<Item.ID>) -> Set<Item.ID> {
    selection.filter { canRemove($0) }
  }

  @ViewBuilder
  private func actionMenuContent(for selection: Set<Item.ID>) -> some View {
    let singleID = selection.count == 1 ? selection.first : nil
    let editableID = singleID.flatMap { canEdit($0) ? $0 : nil }
    let duplicableID = singleID.flatMap { canDuplicate($0) ? $0 : nil }
    let removableSelection = removableIDs(from: selection)
    let hasSingleActions = onEditHandler != nil || onDuplicateHandler != nil
    let hasBaseActions = hasSingleActions || onRemoveHandler != nil

    if let onEditHandler {
      Button(editLabel) {
        if let id = editableID {
          onEditHandler(id)
        }
      }
      .disabled(editableID == nil)
    }
    if let onDuplicateHandler {
      Button(duplicateLabel) {
        if let id = duplicableID {
          undoCoordinator.pendingActionName = duplicateLabel
          onDuplicateHandler(id)
        }
      }
      .disabled(duplicableID == nil)
    }
    if hasSingleActions, onRemoveHandler != nil {
      Divider()
    }
    if onRemoveHandler != nil {
      Button(deleteLabel, role: .destructive) {
        performRemove(removableSelection, undoManager: undoManager)
      }
      .disabled(removableSelection.isEmpty)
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
      let editableID = singleID.flatMap { canEdit($0) ? $0 : nil }
      let duplicableID = singleID.flatMap { canDuplicate($0) ? $0 : nil }
      let removableSelection = removableIDs(from: selection)
      let hasSingleActions = (editableID != nil && onEditHandler != nil) || (duplicableID != nil && onDuplicateHandler != nil)
      let hasRemoveAction = !removableSelection.isEmpty && onRemoveHandler != nil
      let hasBaseActions = hasSingleActions || hasRemoveAction

      if let id = editableID, let onEditHandler {
        Button(editLabel) {
          onEditHandler(id)
        }
      }
      if let id = duplicableID, let onDuplicateHandler {
        Button(duplicateLabel) {
          undoCoordinator.pendingActionName = duplicateLabel
          onDuplicateHandler(id)
        }
      }
      if hasSingleActions, hasRemoveAction {
        Divider()
      }
      if hasRemoveAction {
        Button(deleteLabel, role: .destructive) {
          performRemove(removableSelection, undoManager: undoManager)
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
    let removable = removableIDs(from: activeSelectedIDs)
    if !removable.isEmpty {
      performRemove(removable, undoManager: undoManager)
    }
  }

  private func matchesExpectedItems(_ actual: [Item], _ expected: [Item]) -> Bool {
    if case .automatic = order {
      return elementsByID(actual) == elementsByID(expected)
    }
    return actual == expected
  }

  private func isSortOrderOnlyChange(from oldValue: [Item], to newValue: [Item]) -> Bool {
    guard case .automatic = order else { return false }
    return elementsByID(oldValue) == elementsByID(newValue)
  }

  private func elementsByID(_ items: [Item]) -> [Item.ID: Item] {
    Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { _, latest in latest })
  }

  private func inferredActionName(from oldValue: [Item], to newValue: [Item]) -> String {
    if newValue.count > oldValue.count {
      return stripEllipsis(addLabel.isEmpty ? "Add \(entityName)" : addLabel)
    }
    if newValue.count < oldValue.count {
      return stripEllipsis(deleteLabel.isEmpty ? "Delete \(entityName)" : deleteLabel)
    }
    if elementsByID(oldValue) == elementsByID(newValue) {
      return "Reorder \(pluralEntityName)"
    }
    return "\(stripEllipsis(editLabel)) \(entityName)"
  }
}

// MARK: - SettingsTableUndoCoordinator

@MainActor
final class SettingsTableUndoCoordinator<Item: Equatable> {
  var skipNextChangeMatching: [Item]?
  var pendingActionName: String?

  func takePendingActionName() -> String? {
    defer { pendingActionName = nil }
    return pendingActionName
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
