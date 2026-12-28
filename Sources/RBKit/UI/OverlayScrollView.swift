import AppKit

open class OverlayScrollView: NSScrollView {

  // MARK: Lifecycle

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
    guard let tableView = notification.object as? NSTableView else { return }
    let row = tableView.selectedRow
    guard row > 0 else { return }

    var leadingRow = row
    while leadingRow > 0, !isSelectableRow(leadingRow - 1, in: tableView) {
      leadingRow -= 1
    }
    guard leadingRow < row else { return }

    let topInset = contentView.contentInsets.top
    let desiredY = leadingRow == 0
      ? -topInset
      : tableView.rect(ofRow: leadingRow).minY - topInset

    guard contentView.bounds.origin.y > desiredY else { return }
    contentView.scroll(to: NSPoint(x: contentView.bounds.origin.x, y: desiredY))
    reflectScrolledClipView(contentView)
  }

  private func isSelectableRow(_ row: Int, in tableView: NSTableView) -> Bool {
    if
      let outlineView = tableView as? NSOutlineView,
      let item = outlineView.item(atRow: row),
      let shouldSelect = outlineView.delegate?.outlineView?(outlineView, shouldSelectItem: item)
    {
      return shouldSelect
    }
    if let shouldSelect = tableView.delegate?.tableView?(tableView, shouldSelectRow: row) {
      return shouldSelect
    }
    return true
  }
}
