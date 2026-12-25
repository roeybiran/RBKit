import AppKit
import Dependencies
import Testing

@testable import RBKit

@MainActor
struct RBLabelTests {
  @Test
  func `intrinsic content size matches text only layout when image is nil`() {
    let label = withDependencies {
      $0.textSizeClient = .liveValue
    } operation: {
      RBLabel(frame: NSRect(x: 0, y: 0, width: 120, height: 24))
    }
    label.stringValue = "Test Title"

    let measuredSize = label.measuredTextFittingSize()

    #expect(label.intrinsicContentSize == NSSize(
      width: ceil((label.horizontalPadding * 2) + measuredSize.width),
      height: ceil(measuredSize.height + (label.verticalPadding * 2)),
    ))
  }

  @Test
  func `intrinsic content size includes image width when image is present`() {
    let label = withDependencies {
      $0.textSizeClient = .liveValue
    } operation: {
      RBLabel(frame: NSRect(x: 0, y: 0, width: 120, height: 24))
    }
    label.stringValue = "Test Title"
    label.image = NSImage(size: NSSize(width: 16, height: 16))

    let measuredSize = label.measuredTextFittingSize()
    let expectedHeight = ceil(max(measuredSize.height, 16) + (label.verticalPadding * 2))
    let expectedImageWidth = max(0, expectedHeight - (label.verticalPadding * 2))

    #expect(label.intrinsicContentSize == NSSize(
      width: ceil((label.horizontalPadding * 2) + expectedImageWidth + measuredSize.width),
      height: expectedHeight,
    ))
  }

  @Test
  func `image only label uses image height for intrinsic content size`() {
    let label = withDependencies {
      $0.textSizeClient = .liveValue
    } operation: {
      RBLabel(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
    }
    label.image = NSImage(size: NSSize(width: 20, height: 20))

    #expect(label.intrinsicContentSize == NSSize(width: 28, height: 24))
  }

  @Test
  func `accessibility value matches string value`() {
    let label = RBLabel()
    label.stringValue = "Recent"

    #expect(label.accessibilityValue() == "Recent")
  }

  @Test
  func `selection state switches tint color`() {
    let label = RBLabel()
    label.contentColor = .systemOrange

    #expect(label.contentTintColor.isEqual(NSColor.systemOrange))

    label.isSelected = true

    #expect(label.contentTintColor.isEqual(NSColor.alternateSelectedControlTextColor))
  }

  @Test
  func `attributed string without a font is measured with the label font`() {
    let label = RBLabel()
    label.fontSize = 24
    label.attributedStringValue = NSAttributedString(string: "Recent")

    #expect(
      label.measuredTextFittingSize()
        == NSAttributedString(string: "Recent", attributes: [.font: label.font]).size()
    )
  }

  @Test
  func `attributed string keeps its own font`() {
    let label = RBLabel()
    let string = NSAttributedString(string: "Recent", attributes: [.font: NSFont.systemFont(ofSize: 30)])
    label.attributedStringValue = string

    #expect(label.measuredTextFittingSize() == string.size())
  }

  @Test
  func `empty attributed string falls back to string value`() {
    let label = withDependencies {
      $0.textSizeClient = .liveValue
    } operation: {
      RBLabel()
    }
    label.stringValue = "Recent"
    let expectedSize = label.measuredTextFittingSize()
    label.attributedStringValue = NSAttributedString()

    #expect(label.measuredTextFittingSize() == expectedSize)
    #expect(label.accessibilityValue() == "Recent")
  }
}
