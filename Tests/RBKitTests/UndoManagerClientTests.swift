import Foundation
import RBKit
import Sharing
import Testing

@MainActor
struct UndoManagerClientTests {

  @Test
  func `registerUndo for shared value undoes and redoes with action name`() {
    let undoManager = UndoManager()
    let client = UndoManagerClient.undoManager(undoManager)
    let shared = Shared(value: ["Alpha", "Beta"])

    let previous = shared.wrappedValue
    _ = shared.withLock { $0.removeLast() }
    client.registerUndo(for: shared, from: previous, actionName: "Delete")

    #expect(shared.wrappedValue == ["Alpha"])
    #expect(undoManager.canUndo)
    #expect(undoManager.undoActionName == "Delete")

    undoManager.undo()
    #expect(shared.wrappedValue == ["Alpha", "Beta"])
    #expect(undoManager.canRedo)

    undoManager.redo()
    #expect(shared.wrappedValue == ["Alpha"])
  }

  @Test
  func `registerUndo for shared value is a no-op when value did not change`() {
    let undoManager = UndoManager()
    let client = UndoManagerClient.undoManager(undoManager)
    let shared = Shared(value: ["Alpha"])

    client.registerUndo(for: shared, from: ["Alpha"], actionName: "Edit")
    #expect(!undoManager.canUndo)
  }
}
