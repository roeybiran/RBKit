import AppKit

open class OverlayScrollView: NSScrollView {

  // MARK: Lifecycle

  public override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    installClipView()
  }

  public required init?(coder: NSCoder) {
    super.init(coder: coder)
    installClipView()
  }

  // MARK: Open

  open override var scrollerStyle: NSScroller.Style {
    get { .overlay }
    set { super.scrollerStyle = .overlay }
  }

  // MARK: Private

  /// `NSTableView.scrollRowToVisible(_:)` (including `NSOutlineView`) calls `NSClipView.scroll(to:)`
  /// with only the target row's rect, which leaves non-selectable section headers above it—and the
  /// top `.inset` padding on the first section—clipped off the top when navigating upward.
  /// Intercepting programmatic upward scrolls here reveals leading non-selectable headers for both
  /// `NSTableView` and `NSOutlineView` without requiring per-app workarounds or custom subclasses.
  private final class ClipView: NSClipView {

    // MARK: Internal

    override func scroll(to newOrigin: NSPoint) {
      guard
        newOrigin.y < bounds.origin.y,
        !isInteractiveScrollEvent(NSApp?.currentEvent),
        let tableView = documentView as? NSTableView
      else {
        super.scroll(to: newOrigin)
        return
      }

      let visibleTopY = newOrigin.y + contentInsets.top
      let targetRow = tableView.row(at: NSPoint(x: tableView.bounds.midX, y: visibleTopY + 1))
      guard targetRow > 0 else {
        super.scroll(to: newOrigin)
        return
      }

      var leadingRow = targetRow
      while leadingRow > 0, !isSelectableRow(leadingRow - 1, in: tableView) {
        leadingRow -= 1
      }

      guard leadingRow < targetRow, isSelectableRow(targetRow, in: tableView) else {
        super.scroll(to: newOrigin)
        return
      }

      var adjustedOrigin = newOrigin
      adjustedOrigin.y = leadingRow == 0
        ? -contentInsets.top
        : tableView.rect(ofRow: leadingRow).minY - contentInsets.top
      super.scroll(to: adjustedOrigin)
    }

    // MARK: Private

    private func isInteractiveScrollEvent(_ event: NSEvent?) -> Bool {
      guard let type = event?.type else { return false }
      return type == .scrollWheel || type == .leftMouseDragged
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

  private func installClipView() {
    guard !(contentView is ClipView) else { return }
    let clipView = ClipView(frame: contentView.frame)
    clipView.drawsBackground = contentView.drawsBackground
    clipView.backgroundColor = contentView.backgroundColor
    clipView.copiesOnScroll = contentView.copiesOnScroll
    contentView = clipView
  }
}
