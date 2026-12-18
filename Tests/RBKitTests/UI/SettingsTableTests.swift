import Foundation
import SwiftUI
import Testing
@testable import RBKit

@MainActor
struct SettingsTableTests {

  // MARK: Internal

  @Test
  func `modifiers without custom labels should derive defaults from entityName`() {
    let table = makeTable(entityName: "Script", pluralEntityName: "Scripts")
      .onAdd { }
      .onRemove { _ in }
      .onEdit { _ in }
      .onDuplicate { _ in }

    #expect(table.addLabel == "Add Script…")
    #expect(table.deleteLabel == "Delete Script")
    #expect(table.editLabel == "Edit")
    #expect(table.duplicateLabel == "Duplicate")
    #expect(table.stripEllipsis(table.addLabel) == "Add Script")
    #expect(table.stripEllipsis("Remove...") == "Remove")
  }

  @Test
  func `modifiers with custom labels should override defaults`() {
    let table = makeTable(entityName: "Script", pluralEntityName: "Scripts")
      .onAdd(label: "New Script…") { }
      .onRemove(label: "Move to Trash") { _ in }
      .onEdit(label: "Open in External Editor") { _ in }
      .onDuplicate(label: "Clone") { _ in }

    #expect(table.addLabel == "New Script…")
    #expect(table.deleteLabel == "Move to Trash")
    #expect(table.editLabel == "Open in External Editor")
    #expect(table.duplicateLabel == "Clone")
  }

  @Test
  func `emptyDescription should be derived only when onAdd is set`() {
    let withoutAdd = makeTable(entityName: "Script", pluralEntityName: "Scripts")
    #expect(withoutAdd.emptyDescription == nil)

    let withAdd = withoutAdd.onAdd { }
    #expect(withAdd.emptyDescription == "To add a new script, click the + button.")
  }

  @Test
  func `activeSelectedIDs should ignore stale IDs not in items`() {
    let table = makeTable(selection: ["1", "stale-id"])

    #expect(table.activeSelectedIDs == ["1"])
    #expect(!table.isSelectionEmpty)

    let onlyStale = makeTable(selection: ["stale-id"])
    #expect(onlyStale.activeSelectedIDs.isEmpty)
    #expect(onlyStale.isSelectionEmpty)
  }

  @Test
  func `showsControlGroup and hasSelectionlessMenuItems should reflect configured controls`() {
    let bare = makeTable()
    #expect(!bare.showsControlGroup)
    #expect(!bare.hasSelectionlessMenuItems)

    let withMenu = bare
      .actionMenu()
      .menuItems([
        SettingsTableMenuItem("Reveal") { _ in },
        SettingsTableMenuItem("Open Folder", requiresSelection: false) { _ in },
      ])
    #expect(withMenu.showsControlGroup)
    #expect(withMenu.hasSelectionlessMenuItems)
  }

  @Test
  func `performRemove with undo should register undo and redo on UndoManager`() {
    let initialItems = [
      TestItem(id: "1", name: "Alpha"),
      TestItem(id: "2", name: "Beta"),
    ]
    var currentItems = initialItems
    let undoManager = UndoManager()

    let table = makeTable(items: currentItems)
      .onRemove(
        label: "Move to Trash"
      ) {
        ids in currentItems.removeAll { ids.contains($0.id) }
      } undo: {
        restored in currentItems = restored
      }

    table.performRemove(["1"], undoManager: undoManager)
    #expect(currentItems == [TestItem(id: "2", name: "Beta")])
    #expect(undoManager.canUndo)
    #expect(undoManager.undoActionName == "Move to Trash")

    undoManager.undo()
    #expect(currentItems == initialItems)
    #expect(undoManager.canRedo)

    undoManager.redo()
    #expect(currentItems == [TestItem(id: "2", name: "Beta")])
  }

  // MARK: Private

  private struct TestItem: Identifiable, Equatable, Codable, Transferable, Sendable {
    static var transferRepresentation: some TransferRepresentation {
      CodableRepresentation(contentType: .json)
    }

    let id: String
    var name: String
  }

  private func makeTable(
    items: [TestItem] = [
      TestItem(id: "1", name: "Alpha"),
      TestItem(id: "2", name: "Beta"),
    ],
    selection: Set<String> = [],
    entityName: String = "Rule",
    pluralEntityName: String = "Rules",
  ) -> SettingsTable<TestItem, TableColumn<TestItem, KeyPathComparator<TestItem>, Text, Text>> {
    SettingsTable(
      items,
      selection: .constant(selection),
      order: .manual { _, _ in },
      entityName: entityName,
      pluralEntityName: pluralEntityName,
      contentUnavailableImage: "scroll",
    ) {
      TableColumn("Name", value: \.name)
    }
  }

}
