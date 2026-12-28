import AppKit

open class OverlayScrollView: NSScrollView {

  // MARK: Lifecycle

  public override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    super.scrollerStyle = .overlay
  }

  public required init?(coder: NSCoder) {
    super.init(coder: coder)
    super.scrollerStyle = .overlay
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  // MARK: Open

  open override var scrollerStyle: NSScroller.Style {
    get { .overlay }
    set { super.scrollerStyle = .overlay }
  }

  open override var documentView: NSView? {
    didSet {
      if let oldTable = oldValue as? NSTableView {
        NotificationCenter.default.removeObserver(
          self,
          name: Self.selectionNotificationName(for: oldTable),
          object: oldTable,
        )
      }
      if let tableView = documentView as? NSTableView {
        NotificationCenter.default.addObserver(
          self,
          selector: #selector(handleTableSelectionDidChange(_:)),
          name: Self.selectionNotificationName(for: tableView),
          object: tableView,
        )
      }
    }
  }

  // MARK: Private

  private static func selectionNotificationName(for tableView: NSTableView) -> Notification.Name {
    tableView is NSOutlineView
      ? NSOutlineView.selectionDidChangeNotification
      : NSTableView.selectionDidChangeNotification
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
      tableView.selectedRowIndexes.count == 1
    else {
      return
    }

    let row = tableView.selectedRow
    guard row > 0, row < tableView.numberOfRows, contentView.bounds.height > 0 else { return }

    var leadingRow = row
    while
      leadingRow > 0,
      !isSelectableRow(leadingRow - 1, in: tableView),
      !isFloatingGroupRow(leadingRow - 1, in: tableView)
    {
      leadingRow -= 1
    }
    guard leadingRow < row else { return }

    let topInset = contentView.contentInsets.top
    let bottomInset = contentView.contentInsets.bottom
    let headerTopY = leadingRow == 0
      ? -topInset
      : tableView.rect(ofRow: leadingRow).minY - topInset
    let rowRect = tableView.rect(ofRow: row)
    let minOriginYForSelectedRow = rowRect.maxY - (contentView.bounds.height - bottomInset)
    let targetY = max(headerTopY, minOriginYForSelectedRow)

    let proposedBounds = NSRect(
      origin: NSPoint(x: contentView.bounds.origin.x, y: targetY),
      size: contentView.bounds.size,
    )
    let constrainedOrigin = contentView.constrainBoundsRect(proposedBounds).origin
    guard contentView.bounds.origin.y > constrainedOrigin.y else { return }

    contentView.scroll(to: constrainedOrigin)
    reflectScrolledClipView(contentView)
  }

  private func isPointerSelectionEvent(_ event: NSEvent?) -> Bool {
    guard let type = event?.type else { return false }
    return type == .leftMouseDown || type == .leftMouseDragged
  }

  private func isSelectableRow(_ row: Int, in tableView: NSTableView) -> Bool {
    if let outlineView = tableView as? NSOutlineView {
      guard let item = outlineView.item(atRow: row) else { return false }
      if
        let proposed = outlineView.delegate?.outlineView?(
          outlineView,
          selectionIndexesForProposedSelection: IndexSet(integer: row),
        )
      {
        return proposed.contains(row)
      }
      if let shouldSelect = outlineView.delegate?.outlineView?(outlineView, shouldSelectItem: item) {
        return shouldSelect
      }
      return true
    }

    if
      let proposed = tableView.delegate?.tableView?(
        tableView,
        selectionIndexesForProposedSelection: IndexSet(integer: row),
      )
    {
      return proposed.contains(row)
    }
    if let shouldSelect = tableView.delegate?.tableView?(tableView, shouldSelectRow: row) {
      return shouldSelect
    }
    return true
  }

  private func isFloatingGroupRow(_ row: Int, in tableView: NSTableView) -> Bool {
    guard tableView.floatsGroupRows else { return false }
    if let outlineView = tableView as? NSOutlineView {
      guard let item = outlineView.item(atRow: row) else { return false }
      return outlineView.delegate?.outlineView?(outlineView, isGroupItem: item) ?? false
    }
    return tableView.delegate?.tableView?(tableView, isGroupRow: row) ?? false
  }
}
