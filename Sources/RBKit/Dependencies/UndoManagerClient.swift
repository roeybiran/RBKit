import AppKit
import Dependencies
import DependenciesMacros
import Foundation
import Sharing

// MARK: - UndoManagerClient

@DependencyClient
public struct UndoManagerClient: Sendable {
  public var registerUndo: @MainActor @Sendable (
    _ actionName: String?,
    _ undo: @escaping @MainActor @Sendable () -> Void,
    _ redo: @escaping @MainActor @Sendable () -> Void,
  ) -> Void

  public var undo: @MainActor @Sendable () -> Void
  public var redo: @MainActor @Sendable () -> Void
  public var removeAllActions: @MainActor @Sendable () -> Void
  public var canUndo: @MainActor @Sendable () -> Bool = { false }
  public var canRedo: @MainActor @Sendable () -> Bool = { false }
  public var undoActionName: @MainActor @Sendable () -> String = { "" }
  public var redoActionName: @MainActor @Sendable () -> String = { "" }

  @MainActor
  public static func undoManager(_ undoManager: UndoManager) -> Self {
    let box = MainActorUndoManagerBox(undoManager)
    return Self(
      registerUndo: { actionName, undo, redo in
        registerPair(
          on: box.undoManager,
          actionName: actionName,
          undo: undo,
          redo: redo,
        )
      },
      undo: { box.undoManager.undo() },
      redo: { box.undoManager.redo() },
      removeAllActions: { box.undoManager.removeAllActions() },
      canUndo: { box.undoManager.canUndo },
      canRedo: { box.undoManager.canRedo },
      undoActionName: { box.undoManager.undoActionName },
      redoActionName: { box.undoManager.redoActionName },
    )
  }

  @MainActor
  public func registerUndo<Value: Equatable & Sendable>(
    for shared: Shared<Value>,
    from previous: Value,
    actionName: String?,
  ) {
    let current = shared.wrappedValue
    guard current != previous else { return }
    registerUndo(
      actionName: actionName,
      undo: { shared.withLock { $0 = previous } },
      redo: { shared.withLock { $0 = current } },
    )
  }

}

// MARK: DependencyKey

extension UndoManagerClient: DependencyKey {
  public static let testValue = Self()

  public static var liveValue: Self {
    Self(
      registerUndo: { actionName, undo, redo in
        guard let manager = activeUndoManager() else { return }
        registerPair(
          on: manager,
          actionName: actionName,
          undo: undo,
          redo: redo,
        )
      },
      undo: { activeUndoManager()?.undo() },
      redo: { activeUndoManager()?.redo() },
      removeAllActions: { activeUndoManager()?.removeAllActions() },
      canUndo: { activeUndoManager()?.canUndo ?? false },
      canRedo: { activeUndoManager()?.canRedo ?? false },
      undoActionName: { activeUndoManager()?.undoActionName ?? "" },
      redoActionName: { activeUndoManager()?.redoActionName ?? "" },
    )
  }

}

extension DependencyValues {
  public var undoManagerClient: UndoManagerClient {
    get { self[UndoManagerClient.self] }
    set { self[UndoManagerClient.self] = newValue }
  }
}

// MARK: - MainActorUndoManagerBox

@MainActor
private final class MainActorUndoManagerBox: Sendable {

  // MARK: Lifecycle

  init(_ undoManager: UndoManager) {
    self.undoManager = undoManager
  }

  // MARK: Internal

  let undoManager: UndoManager
}

@MainActor
private func activeUndoManager() -> UndoManager? {
  var window = NSApp?.keyWindow ?? NSApp?.mainWindow
  while let parent = window?.sheetParent {
    window = parent
  }
  return window?.undoManager
}

@MainActor
private func registerPair(
  on manager: UndoManager,
  actionName: String?,
  undo: @escaping @MainActor @Sendable () -> Void,
  redo: @escaping @MainActor @Sendable () -> Void,
) {
  manager.registerUndo(withTarget: manager) { target in
    MainActor.assumeIsolated {
      undo()
      registerPair(
        on: target,
        actionName: actionName,
        undo: redo,
        redo: undo,
      )
    }
  }
  if let actionName {
    manager.setActionName(actionName)
  }
}
