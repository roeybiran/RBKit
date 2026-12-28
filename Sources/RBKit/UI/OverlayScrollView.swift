import AppKit

open class OverlayScrollView: NSScrollView {

  // MARK: Lifecycle

  public override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    configureOverlayScrollerStyle()
  }

  public required init?(coder: NSCoder) {
    super.init(coder: coder)
    configureOverlayScrollerStyle()
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  // MARK: Open

  nonisolated open override var scrollerStyle: NSScroller.Style {
    get { .overlay }
    set {
      MainActor.assumeIsolated {
        super.scrollerStyle = .overlay
      }
    }
  }

  open override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    syncTableSelectionObserver()
  }

  open override func layout() {
    super.layout()
    syncTableSelectionObserver()
  }

  open override func reflectScrolledClipView(_ cView: NSClipView) {
    super.reflectScrolledClipView(cView)
    syncTableSelectionObserver()
  }

  // MARK: Private

  private weak var observedTableView: NSTableView?

  private static func selectionNotificationName(for tableView: NSTableView) -> Notification.Name {
    tableView is NSOutlineView
      ? NSOutlineView.selectionDidChangeNotification
      : NSTableView.selectionDidChangeNotification
  }

  private func configureOverlayScrollerStyle() {
    scrollerStyle = .overlay
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handlePreferredScrollerStyleDidChange(_:)),
      name: NSScroller.preferredScrollerStyleDidChangeNotification,
      object: nil,
    )
  }

  @objc
  private func handlePreferredScrollerStyleDidChange(_: Notification) {
    scrollerStyle = .overlay
  }

  private func syncTableSelectionObserver() {
    let currentTableView = documentView as? NSTableView
    guard currentTableView !== observedTableView else { return }

    if let oldTable = observedTableView {
      NotificationCenter.default.removeObserver(
        self,
        name: Self.selectionNotificationName(for: oldTable),
        object: oldTable,
      )
    }
    observedTableView = currentTableView
    if let tableView = currentTableView {
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(handleTableSelectionDidChange(_:)),
        name: Self.selectionNotificationName(for: tableView),
        object: tableView,
      )
    }
  }

  /// `NSTableView.scrollRowToVisible(_:)` (including `NSOutlineView`) only ensures the selected
  /// row's own rect is visible—and becomes a no-op if that row is already inside `visibleRect`—which
  /// leaves non-selectable section headers above it (and the top `.inset` padding on the first
  /// section) clipped off the top when navigating upward. Observing selection changes here reveals
  /// leading non-selectable headers for both `NSTableView` and `NSOutlineView` with zero work during
  /// manual scrolling.
  @objc
  private func handleTableSelectionDidChange(_ notification: Notification) {
    guard
      let tableView = notification.object as? NSTableView,
      tableView === documentView,
      !isPointerSelectionEvent(NSApp?.currentEvent),
      tableView.numberOfSelectedRows == 1
    else {
      return
    }

    let bounds = contentView.bounds
    let row = tableView.selectedRow
    guard row > 0, row < tableView.numberOfRows, bounds.height > 0 else { return }

    let topInset = contentView.contentInsets.top
    guard bounds.origin.y > -topInset else { return }

    let bottomInset = contentView.contentInsets.bottom
    let rowRect = tableView.rect(ofRow: row)
    let minOriginYForSelectedRow = rowRect.maxY - (bounds.height - bottomInset)
    guard minOriginYForSelectedRow < bounds.origin.y else { return }

    let floatsGroupRows = tableView.floatsGroupRows
    let outlineView = tableView as? NSOutlineView
    let outlineDelegate = outlineView?.delegate
    let tableDelegate = outlineView == nil ? tableView.delegate : nil

    var leadingRow = row
    var headerTopY = rowRect.minY - topInset
    while leadingRow > 0, headerTopY > minOriginYForSelectedRow {
      let candidate = leadingRow - 1
      if let outlineView {
        guard let item = outlineView.item(atRow: candidate) else {
          leadingRow = candidate
          headerTopY = leadingRow == 0
            ? -topInset
            : tableView.rect(ofRow: leadingRow).minY - topInset
          continue
        }
        if floatsGroupRows, outlineDelegate?.outlineView?(outlineView, isGroupItem: item) == true {
          break
        }
        if
          let proposed = outlineDelegate?.outlineView?(
            outlineView,
            selectionIndexesForProposedSelection: IndexSet(integer: candidate),
          )
        {
          if proposed.contains(candidate) { break }
        } else if outlineDelegate?.outlineView?(outlineView, shouldSelectItem: item) ?? true {
          break
        }
      } else {
        if floatsGroupRows, tableDelegate?.tableView?(tableView, isGroupRow: candidate) == true {
          break
        }
        if
          let proposed = tableDelegate?.tableView?(
            tableView,
            selectionIndexesForProposedSelection: IndexSet(integer: candidate),
          )
        {
          if proposed.contains(candidate) { break }
        } else if tableDelegate?.tableView?(tableView, shouldSelectRow: candidate) ?? true {
          break
        }
      }

      leadingRow = candidate
      headerTopY = leadingRow == 0
        ? -topInset
        : tableView.rect(ofRow: leadingRow).minY - topInset
    }
    guard leadingRow < row else { return }

    let targetY = max(headerTopY, minOriginYForSelectedRow)
    let proposedBounds = NSRect(
      origin: NSPoint(x: bounds.origin.x, y: targetY),
      size: bounds.size,
    )
    let constrainedOrigin = contentView.constrainBoundsRect(proposedBounds).origin
    guard bounds.origin.y > constrainedOrigin.y else { return }

    contentView.scroll(to: constrainedOrigin)
    reflectScrolledClipView(contentView)
  }

  private func isPointerSelectionEvent(_ event: NSEvent?) -> Bool {
    guard let type = event?.type else { return false }
    return type == .leftMouseDown || type == .leftMouseDragged
  }
}
