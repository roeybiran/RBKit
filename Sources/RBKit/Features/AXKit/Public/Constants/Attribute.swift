import ApplicationServices

// MARK: - Attribute

// /System/Library/Accessibility/AccessibilityDefinitions.plist

public struct Attribute<T>: Equatable, Sendable {

  // MARK: Lifecycle

  public init(_ name: AttributeName) {
    self.name = name.rawValue
  }

  public init(_ string: String) {
    name = string
  }

  // MARK: Public

  public static var alternateUIVisible: Attribute<Bool> {
    Attribute<Bool>(.alternateUIVisible)
  }

  public static var attributedStringForRangeParameterized: Attribute<NSAttributedString> {
    Attribute<NSAttributedString>(.attributedStringForRangeParameterized)
  }

  public static var boundsForRangeParameterized: Attribute<CGRect> {
    Attribute<CGRect>(.boundsForRangeParameterized)
  }

  public static var cellForColumnAndRowParameterized: Attribute<Any> {
    Attribute<Any>(.cellForColumnAndRowParameterized)
  }

  public static var clearButton: Attribute<Any> {
    Attribute<Any>(.clearButton)
  }

  public static var columnCount: Attribute<Int> {
    Attribute<Int>(.columnCount)
  }

  public static var columnHeaderUIElements: Attribute<Any> {
    Attribute<Any>(.columnHeaderUIElements)
  }

  public static var columnIndexRange: Attribute<CFRange> {
    Attribute<CFRange>(.columnIndexRange)
  }

  public static var columnTitles: Attribute<[String]> {
    Attribute<[String]>(.columnTitles)
  }

  public static var criticalValue: Attribute<T> {
    Attribute<T>(.criticalValue)
  }

  public static var description: Attribute<String> {
    Attribute<String>(.description)
  }

  public static var disclosing: Attribute<Bool> {
    Attribute<Bool>(.disclosing)
  }

  public static var disclosureLevel: Attribute<Int> {
    Attribute<Int>(.disclosureLevel)
  }

  public static var document: Attribute<String> {
    Attribute<String>(.document)
  }

  public static var edited: Attribute<Bool> {
    Attribute<Bool>(.edited)
  }

  public static var elementBusy: Attribute<Bool> {
    Attribute<Bool>(.elementBusy)
  }

  public static var enabled: Attribute<Bool> {
    Attribute<Bool>(.enabled)
  }

  public static var expanded: Attribute<Bool> {
    Attribute<Bool>(.expanded)
  }

  public static var filename: Attribute<String> {
    Attribute<String>(.filename)
  }

  public static var focused: Attribute<Bool> {
    Attribute<Bool>(.focused)
  }

  public static var frame: Attribute<CGRect> {
    Attribute<CGRect>(.frame)
  }

  public static var frontmost: Attribute<Bool> {
    Attribute<Bool>(.frontmost)
  }

  public static var help: Attribute<String> {
    Attribute<String>(.help)
  }

  public static var hidden: Attribute<Bool> {
    Attribute<Bool>(.hidden)
  }

  public static var horizontalUnitDescription: Attribute<String> {
    Attribute<String>(.horizontalUnitDescription)
  }

  public static var horizontalUnits: Attribute<String> {
    Attribute<String>(.horizontalUnits)
  }

  public static var identifier: Attribute<String> {
    Attribute<String>(.identifier)
  }

  public static var index: Attribute<Int> {
    Attribute<Int>(.index)
  }

  public static var insertionPointLineNumber: Attribute<Int> {
    Attribute<Int>(.insertionPointLineNumber)
  }

  public static var isApplicationRunning: Attribute<Bool> {
    Attribute<Bool>(.isApplicationRunning)
  }

  public static var isEditable: Attribute<Bool> {
    Attribute<Bool>(.isEditable)
  }

  public static var labelValue: Attribute<Int> {
    Attribute<Int>(.labelValue)
  }

  public static var layoutPointForScreenPointParameterized: Attribute<CGPoint> {
    Attribute<CGPoint>(.layoutPointForScreenPointParameterized)
  }

  public static var layoutSizeForScreenSizeParameterized: Attribute<CGSize> {
    Attribute<CGSize>(.layoutSizeForScreenSizeParameterized)
  }

  public static var lineForIndexParameterized: Attribute<Int> {
    Attribute<Int>(.lineForIndexParameterized)
  }

  public static var main: Attribute<Bool> {
    Attribute<Bool>(.main)
  }

  public static var markerType: Attribute<String> {
    Attribute<String>(.markerType)
  }

  public static var markerTypeDescription: Attribute<String> {
    Attribute<String>(.markerTypeDescription)
  }

  public static var matteHole: Attribute<CGRect> {
    Attribute<CGRect>(.matteHole)
  }

  public static var menuItemCmdChar: Attribute<String> {
    Attribute<String>(.menuItemCmdChar)
  }

  public static var menuItemCmdGlyph: Attribute<Int> {
    Attribute<Int>(.menuItemCmdGlyph)
  }

  public static var menuItemCmdModifiers: Attribute<MenuItemModifiers> {
    Attribute<MenuItemModifiers>(.menuItemCmdModifiers)
  }

  public static var menuItemCmdVirtualKey: Attribute<Int> {
    Attribute<Int>(.menuItemCmdVirtualKey)
  }

  public static var menuItemMarkChar: Attribute<String> {
    Attribute<String>(.menuItemMarkChar)
  }

  public static var minimized: Attribute<Bool> {
    Attribute<Bool>(.minimized)
  }

  public static var modal: Attribute<Bool> {
    Attribute<Bool>(.modal)
  }

  public static var numberOfCharacters: Attribute<Int> {
    Attribute<Int>(.numberOfCharacters)
  }

  public static var orderedByRow: Attribute<Any> {
    Attribute<Any>(.orderedByRow)
  }

  public static var orientation: Attribute<Orientation> {
    Attribute<Orientation>(.orientation)
  }

  public static var placeholderValue: Attribute<String> {
    Attribute<String>(.placeholderValue)
  }

  public static var position: Attribute<CGPoint> {
    Attribute<CGPoint>(.position)
  }

  public static var rangeForIndexParameterized: Attribute<Any> {
    Attribute<Any>(.rangeForIndexParameterized)
  }

  public static var rangeForLineParameterized: Attribute<Any> {
    Attribute<Any>(.rangeForLineParameterized)
  }

  public static var rangeForPositionParameterized: Attribute<Any> {
    Attribute<Any>(.rangeForPositionParameterized)
  }

  public static var role: Attribute<String> {
    Attribute<String>(.role)
  }

  public static var roleDescription: Attribute<String> {
    Attribute<String>(.roleDescription)
  }

  public static var rowCount: Attribute<Any> {
    Attribute<Any>(.rowCount)
  }

  public static var rowHeaderUIElements: Attribute<Any> {
    Attribute<Any>(.rowHeaderUIElements)
  }

  public static var rowIndexRange: Attribute<Any> {
    Attribute<Any>(.rowIndexRange)
  }

  public static var RTFForRangeParameterized: Attribute<Any> {
    Attribute<Any>(.RTFForRangeParameterized)
  }

  public static var screenPointForLayoutPointParameterized: Attribute<Any> {
    Attribute<Any>(.screenPointForLayoutPointParameterized)
  }

  public static var screenSizeForLayoutSizeParameterized: Attribute<Any> {
    Attribute<Any>(.screenSizeForLayoutSizeParameterized)
  }

  public static var searchButton: Attribute<Any> {
    Attribute<Any>(.searchButton)
  }

  public static var selected: Attribute<Bool> {
    Attribute<Bool>(.selected)
  }

  public static var selectedCells: Attribute<Any> {
    Attribute<Any>(.selectedCells)
  }

  public static var selectedText: Attribute<String> {
    Attribute<String>(.selectedText)
  }

  public static var selectedTextRange: Attribute<CFRange> {
    Attribute<CFRange>(.selectedTextRange)
  }

  public static var selectedTextRanges: Attribute<[CFRange]> {
    Attribute<[CFRange]>(.selectedTextRanges)
  }

  public static var sharedCharacterRange: Attribute<CFRange> {
    Attribute<CFRange>(.sharedCharacterRange)
  }

  public static var size: Attribute<CGSize> {
    Attribute<CGSize>(.size)
  }

  public static var sortDirection: Attribute<SortDirection> {
    Attribute<SortDirection>(.sortDirection)
  }

  public static var stringForRangeParameterized: Attribute<Any> {
    Attribute<Any>(.stringForRangeParameterized)
  }

  public static var styleRangeForIndexParameterized: Attribute<Any> {
    Attribute<Any>(.styleRangeForIndexParameterized)
  }

  public static var subrole: Attribute<String> {
    Attribute<String>(.subrole)
  }

  public static var text: Attribute<Any> {
    Attribute<Any>(.text)
  }

  public static var title: Attribute<String> {
    Attribute<String>(.title)
  }

  public static var unitDescription: Attribute<Any> {
    Attribute<Any>(.unitDescription)
  }

  public static var units: Attribute<Any> {
    Attribute<Any>(.units)
  }

  public static var URL: Attribute<URL> {
    Attribute<URL>(.URL)
  }

  public static var value: Attribute<T> {
    Attribute<T>(.value)
  }

  public static var valueDescription: Attribute<String> {
    Attribute<String>(.valueDescription)
  }

  public static var valueWraps: Attribute<Bool> {
    Attribute<Bool>(.valueWraps)
  }

  public static var verticalUnitDescription: Attribute<Any> {
    Attribute<Any>(.verticalUnitDescription)
  }

  public static var verticalUnits: Attribute<Any> {
    Attribute<Any>(.verticalUnits)
  }

  public static var visibleCells: Attribute<Any> {
    Attribute<Any>(.visibleCells)
  }

  public static var visibleCharacterRange: Attribute<CFRange> {
    Attribute<CFRange>(.visibleCharacterRange)
  }

  public static var visibleText: Attribute<Any> {
    Attribute<Any>(.visibleText)
  }

  public static var warningValue: Attribute<Any> {
    Attribute<Any>(.warningValue)
  }

  public static var statusLabel: Attribute<String> {
    Attribute<String>(.statusLabel)
  }

  public let name: String

  public static func allowedValues<A>() -> Attribute<[A]> {
    Attribute<[A]>(.allowedValues)
  }

  public static func handles<A>() -> Attribute<[A]> {
    Attribute<[A]>(.handles)
  }

  public static func maxValue<A>() -> Attribute<A> {
    Attribute<A>(.maxValue)
  }

  public static func minValue<A>() -> Attribute<A> {
    Attribute<A>(.minValue)
  }

  public static func valueIncrement<A>() -> Attribute<A> {
    Attribute<A>(.valueIncrement)
  }

  /// As of macOS Sonoma, this attribute returns a single AXUIElement, instead of an array like it used to. This is either a bug on Apple’s end, or undocumented breaking change. Filed as **FB12308385**.
  public static func servesAsTitleForUIElements() -> Attribute<Any> {
    Attribute<Any>(.servesAsTitleForUIElements)
  }
}
