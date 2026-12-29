import AppKit
import RBKit
import Testing

@MainActor
struct OverlayScrollViewTests {

  // MARK: Internal

  @Test
  func `scrollerStyle always stays overlay`() {
    let scrollView = OverlayScrollView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    #expect(scrollView.scrollerStyle == .overlay)
    scrollView.scrollerStyle = .legacy
    #expect(scrollView.scrollerStyle == .overlay)
  }

  @Test
  func `scrollerStyle and documentView getters are safe from background scroll queue`() async {
    let overlayScrollView = OverlayScrollView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    overlayScrollView.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 400))

    let fadingScrollView = FadingOverlayScrollView(axis: .vertical, frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    fadingScrollView.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 400))

    let horizontalFadingScrollView = FadingOverlayScrollView(
      axis: .horizontal,
      frame: NSRect(x: 0, y: 0, width: 200, height: 100),
    )
    horizontalFadingScrollView.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 600, height: 100))

    nonisolated(unsafe) let views: [NSScrollView] = [
      overlayScrollView,
      fadingScrollView,
      horizontalFadingScrollView,
    ]

    let results: [(NSScroller.Style, Bool)] = await withCheckedContinuation { continuation in
      DispatchQueue.global(qos: .userInitiated).async {
        let collected = views.map { scrollView -> (NSScroller.Style, Bool) in
          let style = scrollView.scrollerStyle
          let hasDocumentView = scrollView.value(forKey: "documentView") != nil
          return (style, hasDocumentView)
        }
        continuation.resume(returning: collected)
      }
    }

    for (style, hasDocumentView) in results {
      #expect(style == .overlay)
      #expect(hasDocumentView)
    }
  }

  @Test
  func `selecting first row in section reveals leading header when scrolled off-screen or slightly obscured`() {
    let (scrollView, tableView, delegate) = makeTableSetup(nonSelectableRows: [0, 6])
    _ = delegate

    tableView.selectRowIndexes([15], byExtendingSelection: false)
    tableView.scrollRowToVisible(15)
    #expect(scrollView.contentView.bounds.origin.y > 0)

    tableView.selectRowIndexes([7], byExtendingSelection: false)
    tableView.scrollRowToVisible(7)
    let expectedSectionOrigin = tableView.rect(ofRow: 6).minY - scrollView.contentView.contentInsets.top
    #expect(scrollView.contentView.bounds.origin.y == expectedSectionOrigin)

    scrollView.contentView.scroll(to: NSPoint(x: 0, y: 20))
    tableView.selectRowIndexes([2], byExtendingSelection: false)
    tableView.selectRowIndexes([1], byExtendingSelection: false)
    tableView.scrollRowToVisible(1)
    #expect(scrollView.contentView.bounds.origin.y == -scrollView.contentView.contentInsets.top)
  }

  @Test
  func `respects non-zero top content inset`() {
    let (scrollView, tableView, delegate) = makeTableSetup(nonSelectableRows: [0, 6], topInset: 24)
    _ = delegate

    tableView.selectRowIndexes([15], byExtendingSelection: false)
    tableView.scrollRowToVisible(15)

    tableView.selectRowIndexes([7], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == tableView.rect(ofRow: 6).minY - 24)

    tableView.selectRowIndexes([1], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == -24)
  }

  @Test
  func `walks back across consecutive non-selectable rows`() {
    let (scrollView, tableView, delegate) = makeTableSetup(nonSelectableRows: [0, 1, 5, 6])
    _ = delegate

    tableView.selectRowIndexes([15], byExtendingSelection: false)
    tableView.scrollRowToVisible(15)

    tableView.selectRowIndexes([7], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == tableView.rect(ofRow: 5).minY)

    tableView.selectRowIndexes([2], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 0)
  }

  @Test
  func `keeps selected row visible when leading non-selectable block is taller than viewport`() {
    let (scrollView, tableView, delegate) = makeTableSetup(
      nonSelectableRows: [0, 1, 2, 3, 4],
      viewportHeight: 80,
    )
    _ = delegate

    tableView.selectRowIndexes([15], byExtendingSelection: false)
    tableView.scrollRowToVisible(15)

    tableView.selectRowIndexes([5], byExtendingSelection: false)
    let visibleRect = scrollView.contentView.documentVisibleRect
    let row5Rect = tableView.rect(ofRow: 5)
    #expect(row5Rect.maxY <= visibleRect.maxY + 0.5)
  }

  @Test
  func `clamps origin on short documents`() {
    let (scrollView, tableView, delegate) = makeTableSetup(
      rowCount: 3,
      nonSelectableRows: [0],
      viewportHeight: 200,
    )
    _ = delegate

    tableView.selectRowIndexes([2], byExtendingSelection: false)
    tableView.selectRowIndexes([1], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 0)
  }

  @Test
  func `does not scroll on non-leading row, downward selection, multi-selection, deselection, or row zero`() {
    let (scrollView, tableView, delegate) = makeTableSetup(nonSelectableRows: [0, 6])
    _ = delegate

    tableView.selectRowIndexes([1], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 0)

    tableView.selectRowIndexes([7], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 0)

    scrollView.contentView.scroll(to: NSPoint(x: 0, y: 200))
    tableView.selectRowIndexes([8], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 200)

    tableView.selectRowIndexes(IndexSet([7, 8]), byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 200)

    tableView.deselectAll(nil)
    #expect(scrollView.contentView.bounds.origin.y == 200)
  }

  @Test
  func `does not jump over floating group rows`() {
    let (scrollView, tableView, delegate) = makeTableSetup(
      nonSelectableRows: [0, 6],
      groupRows: [0, 6],
      floatsGroupRows: true,
    )
    _ = delegate

    tableView.selectRowIndexes([15], byExtendingSelection: false)
    tableView.scrollRowToVisible(15)
    let originAfterRow15 = scrollView.contentView.bounds.origin.y

    tableView.selectRowIndexes([7], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == originAfterRow15)
  }

  @Test
  func `respects selectionIndexesForProposedSelection delegate method`() {
    let scrollView = OverlayScrollView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    let tableView = NSTableView(frame: NSRect(x: 0, y: 0, width: 200, height: 500))
    tableView.headerView = nil
    tableView.style = .inset
    tableView.floatsGroupRows = false
    tableView.rowHeight = 26
    tableView.intercellSpacing = NSSize(width: 0, height: 1)
    tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("col")))

    let delegate = ProposedSelectionDelegate(nonSelectableRows: [0, 6])
    tableView.dataSource = delegate
    tableView.delegate = delegate
    scrollView.documentView = tableView
    tableView.reloadData()
    tableView.layoutSubtreeIfNeeded()

    tableView.selectRowIndexes([15], byExtendingSelection: false)
    tableView.scrollRowToVisible(15)
    tableView.selectRowIndexes([7], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == tableView.rect(ofRow: 6).minY)
  }

  @Test
  func `works with NSOutlineView using outlineView shouldSelectItem`() {
    let scrollView = FadingOverlayScrollView(axis: .vertical, frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    let outlineView = NSOutlineView(frame: NSRect(x: 0, y: 0, width: 200, height: 500))
    outlineView.headerView = nil
    outlineView.style = .inset
    outlineView.floatsGroupRows = false
    outlineView.rowHeight = 26
    outlineView.intercellSpacing = NSSize(width: 0, height: 1)
    let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("col"))
    outlineView.addTableColumn(column)
    outlineView.outlineTableColumn = column

    let delegate = StubOutlineDelegate(nonSelectableIndices: [0, 6])
    outlineView.dataSource = delegate
    outlineView.delegate = delegate
    scrollView.documentView = outlineView
    outlineView.reloadData()
    outlineView.layoutSubtreeIfNeeded()

    outlineView.selectRowIndexes([15], byExtendingSelection: false)
    outlineView.scrollRowToVisible(15)
    #expect(scrollView.contentView.bounds.origin.y > 0)

    outlineView.selectRowIndexes([7], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == outlineView.rect(ofRow: 6).minY)

    scrollView.contentView.scroll(to: NSPoint(x: 0, y: 20))
    outlineView.selectRowIndexes([2], byExtendingSelection: false)
    outlineView.selectRowIndexes([1], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 0)
  }

  @Test
  func `unsubscribes old documentView when replaced`() {
    let (scrollView, oldTable, oldDelegate) = makeTableSetup(nonSelectableRows: [0])
    let (_, newTable, newDelegate) = makeTableSetup(nonSelectableRows: [0])
    _ = (oldDelegate, newDelegate)

    scrollView.documentView = newTable
    scrollView.contentView.scroll(to: NSPoint(x: 0, y: 100))

    oldTable.selectRowIndexes([1], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 100)

    newTable.selectRowIndexes([1], byExtendingSelection: false)
    #expect(scrollView.contentView.bounds.origin.y == 0)
  }

  @Test
  func `fading overlay detaches mask when content fits and attaches on overflow scroll`() {
    let (shortScroll, _, shortDelegate) = makeTableSetup(rowCount: 2, nonSelectableRows: [0], viewportHeight: 200)
    _ = shortDelegate
    shortScroll.layoutSubtreeIfNeeded()
    #expect(shortScroll.layer?.mask == nil)

    let (tallScroll, tallTable, tallDelegate) = makeTableSetup(rowCount: 20, nonSelectableRows: [0], viewportHeight: 100)
    _ = tallDelegate
    tallScroll.layoutSubtreeIfNeeded()
    #expect(tallScroll.layer?.mask != nil)

    tallTable.selectRowIndexes([10], byExtendingSelection: false)
    tallTable.scrollRowToVisible(10)
    #expect(tallScroll.layer?.mask != nil)
  }

  @Test
  func `horizontal fading overlay detaches mask when content fits and attaches on horizontal overflow`() {
    let fittingScroll = FadingOverlayScrollView(axis: .horizontal, frame: NSRect(x: 0, y: 0, width: 300, height: 100))
    fittingScroll.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    fittingScroll.layoutSubtreeIfNeeded()
    #expect(fittingScroll.layer?.mask == nil)

    let wideScroll = FadingOverlayScrollView(axis: .horizontal, frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    wideScroll.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 600, height: 100))
    wideScroll.layoutSubtreeIfNeeded()
    #expect(wideScroll.layer?.mask != nil)

    wideScroll.contentView.scroll(to: NSPoint(x: 150, y: 0))
    wideScroll.reflectScrolledClipView(wideScroll.contentView)
    #expect(wideScroll.layer?.mask != nil)
  }

  // MARK: Private

  private final class StubTableDelegate: NSObject, NSTableViewDataSource, NSTableViewDelegate {

    // MARK: Lifecycle

    init(rowCount: Int, nonSelectableRows: Set<Int>, groupRows: Set<Int>) {
      self.rowCount = rowCount
      self.nonSelectableRows = nonSelectableRows
      self.groupRows = groupRows
    }

    // MARK: Internal

    func numberOfRows(in _: NSTableView) -> Int {
      rowCount
    }

    func tableView(_: NSTableView, shouldSelectRow row: Int) -> Bool {
      !nonSelectableRows.contains(row)
    }

    func tableView(_: NSTableView, isGroupRow row: Int) -> Bool {
      groupRows.contains(row)
    }

    // MARK: Private

    private let rowCount: Int
    private let nonSelectableRows: Set<Int>
    private let groupRows: Set<Int>
  }

  private final class ProposedSelectionDelegate: NSObject, NSTableViewDataSource, NSTableViewDelegate {

    // MARK: Lifecycle

    init(nonSelectableRows: Set<Int>) {
      self.nonSelectableRows = nonSelectableRows
    }

    // MARK: Internal

    func numberOfRows(in _: NSTableView) -> Int {
      20
    }

    func tableView(_: NSTableView, selectionIndexesForProposedSelection proposed: IndexSet) -> IndexSet {
      proposed.subtracting(IndexSet(nonSelectableRows))
    }

    // MARK: Private

    private let nonSelectableRows: Set<Int>
  }

  private final class StubOutlineDelegate: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {

    // MARK: Lifecycle

    init(nonSelectableIndices: Set<Int>) {
      items = (0..<20).map { NSNumber(value: $0) }
      self.nonSelectableIndices = nonSelectableIndices
    }

    // MARK: Internal

    func outlineView(_: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
      item == nil ? items.count : 0
    }

    func outlineView(_: NSOutlineView, child index: Int, ofItem _: Any?) -> Any {
      items[index]
    }

    func outlineView(_: NSOutlineView, isItemExpandable _: Any) -> Bool {
      false
    }

    func outlineView(_: NSOutlineView, shouldSelectItem item: Any) -> Bool {
      guard let number = item as? NSNumber else { return true }
      return !nonSelectableIndices.contains(number.intValue)
    }

    // MARK: Private

    private let items: [NSNumber]
    private let nonSelectableIndices: Set<Int>
  }

  private func makeTableSetup(
    rowCount: Int = 20,
    nonSelectableRows: Set<Int>,
    groupRows: Set<Int> = [],
    floatsGroupRows: Bool = false,
    viewportHeight: CGFloat = 100,
    topInset: CGFloat = 0,
  ) -> (FadingOverlayScrollView, NSTableView, StubTableDelegate) {
    let scrollView = FadingOverlayScrollView(axis: .vertical, frame: NSRect(x: 0, y: 0, width: 200, height: viewportHeight))
    if topInset > 0 {
      scrollView.automaticallyAdjustsContentInsets = false
      scrollView.contentInsets = NSEdgeInsets(top: topInset, left: 0, bottom: 0, right: 0)
    }
    let tableView = NSTableView(frame: NSRect(x: 0, y: 0, width: 200, height: CGFloat(rowCount) * 27 + 20))
    tableView.headerView = nil
    tableView.style = .inset
    tableView.floatsGroupRows = floatsGroupRows
    tableView.rowHeight = 26
    tableView.intercellSpacing = NSSize(width: 0, height: 1)
    tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("col")))

    let delegate = StubTableDelegate(
      rowCount: rowCount,
      nonSelectableRows: nonSelectableRows,
      groupRows: groupRows,
    )
    tableView.dataSource = delegate
    tableView.delegate = delegate
    scrollView.documentView = tableView
    tableView.reloadData()
    tableView.layoutSubtreeIfNeeded()
    return (scrollView, tableView, delegate)
  }
}
