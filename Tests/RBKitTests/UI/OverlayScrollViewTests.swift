import AppKit
import RBKit
import Testing

@MainActor
struct OverlayScrollViewTests {

  // MARK: Internal

  @Test
  func `scrolling up to first selectable row scrolls to top and reveals section headers`() {
    let scrollView = FadingOverlayScrollView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
    let tableView = NSTableView(frame: NSRect(x: 0, y: 0, width: 200, height: 500))
    tableView.headerView = nil
    tableView.style = .inset
    tableView.rowHeight = 26
    tableView.intercellSpacing = NSSize(width: 0, height: 1)
    tableView.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("col")))

    let delegate = StubTableDelegate(nonSelectableRows: [0, 6])
    tableView.dataSource = delegate
    tableView.delegate = delegate
    scrollView.documentView = tableView
    tableView.reloadData()
    tableView.layoutSubtreeIfNeeded()

    tableView.scrollRowToVisible(15)
    #expect(scrollView.contentView.bounds.origin.y > 0)

    tableView.scrollRowToVisible(7)
    let expectedSectionOrigin = tableView.rect(ofRow: 6).minY - scrollView.contentView.contentInsets.top
    #expect(scrollView.contentView.bounds.origin.y == expectedSectionOrigin)

    tableView.scrollRowToVisible(1)
    #expect(scrollView.contentView.bounds.origin.y == -scrollView.contentView.contentInsets.top)
  }

  // MARK: Private

  private final class StubTableDelegate: NSObject, NSTableViewDataSource, NSTableViewDelegate {

    // MARK: Lifecycle

    init(nonSelectableRows: Set<Int>) {
      self.nonSelectableRows = nonSelectableRows
    }

    // MARK: Internal

    func numberOfRows(in _: NSTableView) -> Int {
      20
    }

    func tableView(_: NSTableView, shouldSelectRow row: Int) -> Bool {
      !nonSelectableRows.contains(row)
    }

    // MARK: Private

    private let nonSelectableRows: Set<Int>
  }
}
