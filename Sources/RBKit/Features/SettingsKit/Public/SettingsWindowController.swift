import AppKit
import Combine
import Sharing
import SwiftUI

// MARK: - SettingsWindowController

/// A master-detail settings window, built with `NavigationSplitView`: a sidebar listing the
/// panes, and the selected pane's grouped `Form` in the detail column, with back/forward
/// navigation in the toolbar.
///
/// With a single pane, the sidebar and toolbar are omitted.
///
/// This controller only hosts the SwiftUI interface, so apps built on the AppKit lifecycle can
/// show the window and open a pane programmatically.
open class SettingsWindowController: NSWindowController {

  // MARK: Lifecycle

  public convenience init() {
    self.init(windowNibName: "")
  }

  public convenience init(_ panes: [Pane]) {
    self.init()
    setPanes(panes)
  }

  // MARK: Open

  open class var defaultContentSize: NSSize {
    NSSize(width: 720, height: 560)
  }

  open class var minimumContentSize: NSSize {
    NSSize(width: 600, height: 360)
  }

  open class var singlePaneDefaultContentSize: NSSize {
    NSSize(width: 480, height: 560)
  }

  open class var singlePaneMinimumContentSize: NSSize {
    NSSize(width: 400, height: 360)
  }

  // MARK: Public

  override public func loadWindow() {
    let defaultSize = model.panes.count > 1 ? Self.defaultContentSize : Self.singlePaneDefaultContentSize
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: defaultSize),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: true,
    )
    window.toolbarStyle = .unified
    window.collectionBehavior.insert(.fullScreenNone)
    self.window = window
  }

  public override func windowDidLoad() {
    assert(!model.panes.isEmpty, "you must provide at least one pane")

    guard let window else { return }
    window.autorecalculatesKeyViewLoop = true

    let hasSidebar = model.panes.count > 1
    let defaultSize = hasSidebar ? Self.defaultContentSize : Self.singlePaneDefaultContentSize
    let minimumSize = hasSidebar ? Self.minimumContentSize : Self.singlePaneMinimumContentSize
    let hostingController = NSHostingController(
      rootView: SettingsView(model: model)
        .frame(minWidth: minimumSize.width, minHeight: minimumSize.height)
    )
    hostingController.sizingOptions = [.minSize]
    hostingController.sceneBridgingOptions = .all
    contentViewController = hostingController

    let autosaveName = Self.frameAutosaveName
    if !window.setFrameUsingName(autosaveName) {
      window.setContentSize(defaultSize)
      window.center()
    }
    windowFrameAutosaveName = autosaveName

    model.onSelectionChange = { [weak self] in
      self?.selectionDidChange()
    }
    let storedIdentifier = storedSelectedPaneIdentifier
    let panes = model.panes
    model.restoreSelection(panes.contains { $0.id == storedIdentifier } ? storedIdentifier : panes.first?.id)
    selectionDidChange()

    isSettingsWindowFloatingCancellable = $isSettingsWindowFloating.publisher
      .sink { [weak self] isSettingsWindowFloating in
        self?.window?.level = isSettingsWindowFloating ? .floating : .normal
      }
  }

  @objc
  public func undo(_: Any?) {
    window?.undoManager?.undo()
  }

  @objc
  public func redo(_: Any?) {
    window?.undoManager?.redo()
  }

  public func setPanes(_ panes: [Pane]) {
    assert(!panes.isEmpty, "you must provide at least one pane")
    assert(panes.count == Set(panes.map(\.label)).count, "each pane needs to have a unique label")
    assert(panes.count == Set(panes.map(\.identifier)).count, "each pane needs to have a unique identifier")
    model.setPanes(panes)
  }

  public override func doCommand(by selector: Selector) {
    if selector == #selector(NSSavePanel.cancel(_:)) {
      close()
    } else {
      super.doCommand(by: selector)
    }
  }

  public func openPane(identifier: Pane.ID) {
    guard model.panes.contains(where: { $0.id == identifier }) else { return }
    if isWindowLoaded {
      model.selection = identifier
    } else {
      // Opening the window on a pane is not a navigation the user can go back from.
      _ = window
      model.restoreSelection(identifier)
    }
  }

  // MARK: Internal

  static let frameAutosaveName = "\(SettingsWindowController.self)Frame"

  let model = SettingsModel()

  // MARK: Private

  @Shared(.isSettingsWindowFloating) private var isSettingsWindowFloating = false
  @Shared(.settingsWindowLastPaneIdentifier) private var storedSelectedPaneIdentifier: Pane.ID? = nil
  private var isSettingsWindowFloatingCancellable: AnyCancellable?

  private func selectionDidChange() {
    guard model.panes.count > 1, let selection = model.selection else { return }
    $storedSelectedPaneIdentifier.withLock { $0 = selection }
  }

}

// MARK: NSMenuItemValidation

extension SettingsWindowController: NSMenuItemValidation {
  public func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
    switch menuItem.action {
    case #selector(undo(_:)):
      guard let undoManager = window?.undoManager else { return false }
      menuItem.title = undoManager.undoMenuItemTitle
      return undoManager.canUndo

    case #selector(redo(_:)):
      guard let undoManager = window?.undoManager else { return false }
      menuItem.title = undoManager.redoMenuItemTitle
      return undoManager.canRedo

    default:
      return true
    }
  }
}
