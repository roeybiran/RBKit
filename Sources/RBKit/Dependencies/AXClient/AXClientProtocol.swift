@preconcurrency import ApplicationServices
import CoreFoundation
import Dependencies
import DependenciesMacros
import Foundation

// MARK: - AXClientProtocol

public protocol AXClientProtocol: Sendable {
  associatedtype UIElement: Hashable & Sendable
  associatedtype UIElementValue: Hashable & Sendable
  associatedtype Observer: Hashable & Sendable
  associatedtype RunLoopSource: Hashable & Sendable

  typealias ObserverCallback = (Observer, UIElement, CFString) -> Void
  typealias ObserverCallbackWithInfo = (Observer, UIElement, CFString, CFDictionary) -> Void

  // Process Trust
  func isProcessTrustedWithOptions(_ options: CFDictionary?) -> Bool
  func isProcessTrusted() -> Bool

  // AXUIElement
  func getTypeID() -> CFTypeID
  func attributeNames(element: UIElement, names: UnsafeMutablePointer<CFArray?>) -> AXError
  func attributeValue(element: UIElement, attribute: CFString, value: UnsafeMutablePointer<CFTypeRef?>) -> AXError
  func getAttributeValueCount(element: UIElement, attribute: CFString, count: UnsafeMutablePointer<CFIndex>) -> AXError
  func attributeValues(
    element: UIElement,
    attribute: CFString,
    index: CFIndex,
    maxValues: CFIndex,
    values: UnsafeMutablePointer<CFArray?>,
  ) -> AXError
  func isAttributeSettable(element: UIElement, attribute: CFString, settable: UnsafeMutablePointer<DarwinBoolean>) -> AXError
  func setAttributeValue(element: UIElement, attribute: CFString, value: CFTypeRef) -> AXError
  func multipleAttributeValues(
    element: UIElement,
    attributes: CFArray,
    options: AXCopyMultipleAttributeOptions,
    values: UnsafeMutablePointer<CFArray?>,
  ) -> AXError
  func parameterizedAttributeNames(element: UIElement, names: UnsafeMutablePointer<CFArray?>) -> AXError
  func parameterizedAttributeValue(
    element: UIElement,
    parameterizedAttribute: CFString,
    parameter: CFTypeRef,
    result: UnsafeMutablePointer<CFTypeRef?>,
  ) -> AXError
  func actionNames(element: UIElement, names: UnsafeMutablePointer<CFArray?>) -> AXError
  func actionDescription(element: UIElement, action: CFString, description: UnsafeMutablePointer<CFString?>) -> AXError
  func performAction(element: UIElement, action: CFString) -> AXError
  func elementAtPosition(application: UIElement, x: Float, y: Float, element: UnsafeMutablePointer<UIElement?>) -> AXError
  func application(pid: pid_t) -> UIElement
  func systemWide() -> UIElement
  func getPid(element: UIElement, pid: UnsafeMutablePointer<pid_t>) -> AXError
  func setMessagingTimeout(element: UIElement, timeoutInSeconds: Float) -> AXError

  // AXTextMarker
  // func textMarkerTypeID() -> CFTypeID
  // func textMarker(allocator: CFAllocator?, bytes: UnsafePointer<UInt8>, length: CFIndex) -> AXTextMarker
  // func textMarkerLength(marker: AXTextMarker) -> CFIndex
  // func textMarkerBytePtr(marker: AXTextMarker) -> UnsafePointer<UInt8>

  // AXTextMarkerRange
  // func textMarkerRangeTypeID() -> CFTypeID
  // func textMarkerRange(allocator: CFAllocator?, startMarker: AXTextMarker, endMarker: AXTextMarker) -> AXTextMarkerRange
  // func textMarkerRangeWithBytes(allocator: CFAllocator?, startMarkerBytes: UnsafePointer<UInt8>, startMarkerLength: CFIndex, endMarkerBytes: UnsafePointer<UInt8>, endMarkerLength: CFIndex) -> AXTextMarkerRange
  // func textMarkerRangeStartMarker(textMarkerRange: AXTextMarkerRange) -> AXTextMarker
  // func textMarkerRangeEndMarker(textMarkerRange: AXTextMarkerRange) -> AXTextMarker

  // AXObserver
  func observerGetTypeID() -> CFTypeID
  func observerCreate(application: pid_t, outObserver: UnsafeMutablePointer<Observer?>) -> AXError
  func observerCreateWithInfoCallback(application: pid_t, outObserver: UnsafeMutablePointer<Observer?>) -> AXError
  func observerAddNotification(observer: Observer, element: UIElement, notification: CFString, refcon: UnsafeMutableRawPointer?)
    -> AXError
  func observerRemoveNotification(observer: Observer, element: UIElement, notification: CFString) -> AXError
  func observerGetRunLoopSource(observer: Observer) -> RunLoopSource

  // AXValue.h
  func getAXValueTypeID() -> CFTypeID
  func createAXValue(_ theType: AXValueType, _ valuePtr: UnsafeRawPointer) -> UIElementValue?
  func getAXValueType(_ value: UIElementValue) -> AXValueType
  func getAXValueValue(_ value: UIElementValue, _ theType: AXValueType, _ valuePtr: UnsafeMutableRawPointer) -> Bool

  // Private APIs
  func _getWindow(_ axUiElement: UIElement, _ wid: inout CGWindowID) -> AXError
  func _createElement(withRemoteToken remoteToken: CFData) -> UIElement?
}

extension AXClientProtocol {

  // MARK: Public

  public var AMPMField: Attribute<UIElement> {
    Attribute(.AMPMField)
  }

  public var cancelButton: Attribute<UIElement> {
    Attribute(.cancelButton)
  }

  public var children: Attribute<[UIElement]> {
    Attribute(.children)
  }

  public var closeButton: Attribute<UIElement> {
    Attribute(.closeButton)
  }

  public var columns: Attribute<[UIElement]> {
    Attribute(.columns)
  }

  public var contents: Attribute<[UIElement]> {
    Attribute(.contents)
  }

  public var dayField: Attribute<UIElement> {
    Attribute(.dayField)
  }

  public var decrementButton: Attribute<UIElement> {
    Attribute(.decrementButton)
  }

  public var defaultButton: Attribute<UIElement> {
    Attribute(.defaultButton)
  }

  public var disclosedByRow: Attribute<UIElement> {
    Attribute(.disclosedByRow)
  }

  public var disclosedRows: Attribute<[UIElement]> {
    Attribute(.disclosedRows)
  }

  public var extrasMenuBar: Attribute<UIElement> {
    Attribute(.extrasMenuBar)
  }

  public var focusedUIElement: Attribute<UIElement> {
    Attribute(.focusedUIElement)
  }

  public var focusedWindow: Attribute<UIElement> {
    Attribute(.focusedWindow)
  }

  public var fullScreenButton: Attribute<UIElement> {
    Attribute(.fullScreenButton)
  }

  public var growArea: Attribute<UIElement> {
    Attribute(.growArea)
  }

  public var header: Attribute<UIElement> {
    Attribute(.header)
  }

  public var horizontalScrollBar: Attribute<UIElement> {
    Attribute(.horizontalScrollBar)
  }

  public var hourField: Attribute<UIElement> {
    Attribute(.hourField)
  }

  public var incrementButton: Attribute<UIElement> {
    Attribute(.incrementButton)
  }

  public var incrementor: Attribute<UIElement> {
    Attribute(.incrementor)
  }

  public var labelUIElements: Attribute<[UIElement]> {
    Attribute(.labelUIElements)
  }

  public var linkedUIElements: Attribute<[UIElement]> {
    Attribute(.linkedUIElements)
  }

  public var mainWindow: Attribute<UIElement> {
    Attribute(.mainWindow)
  }

  public var markerUIElements: Attribute<UIElement> {
    Attribute(.markerUIElements)
  }

  public var matteContentUIElement: Attribute<UIElement> {
    Attribute(.matteContentUIElement)
  }

  public var menuBar: Attribute<UIElement> {
    Attribute(.menuBar)
  }

  public var menuItemPrimaryUIElement: Attribute<UIElement> {
    Attribute(.menuItemPrimaryUIElement)
  }

  public var minimizeButton: Attribute<UIElement> {
    Attribute(.minimizeButton)
  }

  public var minuteField: Attribute<UIElement> {
    Attribute(.minuteField)
  }

  public var monthField: Attribute<UIElement> {
    Attribute(.monthField)
  }

  public var nextContents: Attribute<[UIElement]> {
    Attribute(.nextContents)
  }

  public var overflowButton: Attribute<UIElement> {
    Attribute(.overflowButton)
  }

  public var parent: Attribute<UIElement> {
    Attribute(.parent)
  }

  public var previousContents: Attribute<[UIElement]> {
    Attribute(.previousContents)
  }

  public var proxy: Attribute<UIElement> {
    Attribute(.proxy)
  }

  public var rows: Attribute<[UIElement]> {
    Attribute(.rows)
  }

  public var secondField: Attribute<UIElement> {
    Attribute(.secondField)
  }

  public var selectedChildren: Attribute<[UIElement]> {
    Attribute(.selectedChildren)
  }

  public var selectedColumns: Attribute<[UIElement]> {
    Attribute(.selectedColumns)
  }

  public var selectedRows: Attribute<[UIElement]> {
    Attribute(.selectedRows)
  }

  public var sharedFocusElements: Attribute<[UIElement]> {
    Attribute(.sharedFocusElements)
  }

  public var sharedTextUIElements: Attribute<[UIElement]> {
    Attribute(.sharedTextUIElements)
  }

  public var shownMenuUIElement: Attribute<UIElement> {
    Attribute(.shownMenuUIElement)
  }

  public var splitters: Attribute<[UIElement]> {
    Attribute(.splitters)
  }

  public var tabs: Attribute<[UIElement]> {
    Attribute(.tabs)
  }

  public var titleUIElement: Attribute<UIElement> {
    Attribute(.titleUIElement)
  }

  public var toolbarButton: Attribute<UIElement> {
    Attribute(.toolbarButton)
  }

  public var topLevelUIElement: Attribute<UIElement> {
    Attribute(.topLevelUIElement)
  }

  public var verticalScrollBar: Attribute<UIElement> {
    Attribute(.verticalScrollBar)
  }

  public var visibleChildren: Attribute<[UIElement]> {
    Attribute(.visibleChildren)
  }

  public var visibleColumns: Attribute<[UIElement]> {
    Attribute(.visibleColumns)
  }

  public var visibleRows: Attribute<[UIElement]> {
    Attribute(.visibleRows)
  }

  public var window: Attribute<UIElement> {
    Attribute(.window)
  }

  public var windows: Attribute<[UIElement]> {
    Attribute(.windows)
  }

  public var yearField: Attribute<UIElement> {
    Attribute(.yearField)
  }

  public var zoomButton: Attribute<UIElement> {
    Attribute(.zoomButton)
  }

  public var focusedApplication: Attribute<UIElement> {
    Attribute(.focusedApplication)
  }

  @discardableResult
  public func isProcessTrusted(target: AXTrustTarget = .allApplications, usePrompt: Bool) -> Bool {
    if #available(macOS 27.3, *) {
      switch target {
      case .allApplications:
        let targetKey = kAXTrustedCheckOptionTargetBundleIdentifier as NSString
        let targetValue = kAXTrustedCheckTargetAllApplications
        let preflight = isProcessTrustedWithOptions([targetKey: targetValue] as CFDictionary)
        if usePrompt, !preflight {
          let promptOptions: [NSString: Any] = [
            targetKey: targetValue,
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString: kCFBooleanTrue as Any,
          ]
          return isProcessTrustedWithOptions(promptOptions as CFDictionary)
        }
        return preflight

      case .applications(let bundleIdentifiers):
        let targetKey = kAXTrustedCheckOptionTargetBundleIdentifier as NSString
        let targetValue = bundleIdentifiers as CFArray
        let preflight = isProcessTrustedWithOptions([targetKey: targetValue] as CFDictionary)
        if usePrompt, !preflight {
          let promptOptions: [NSString: Any] = [
            targetKey: targetValue,
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString: kCFBooleanTrue as Any,
          ]
          return isProcessTrustedWithOptions(promptOptions as CFDictionary)
        }
        return preflight

      case .any:
        break
      }
    }

    let preflight = isProcessTrusted()
    if usePrompt, !preflight {
      let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): kCFBooleanTrue] as CFDictionary
      return isProcessTrustedWithOptions(opts)
    } else {
      return preflight
    }
  }

  public func attributeNames(element: UIElement) throws(AXClientError) -> [String] {
    var names: CFArray?
    let result = attributeNames(element: element, names: &names)
    guard result == .success else { throw AXClientError(axError: result) }
    return ((names as? [CFString]) as? [String]) ?? []
  }

  public func attributeValue<A>(element: UIElement, for a0: Attribute<A>) throws(AXClientError) -> A {
    var value: CFTypeRef?
    let result = attributeValue(element: element, attribute: a0.name as CFString, value: &value)
    guard result == .success else { throw AXClientError(axError: result) }
    guard let value = cast(value.map(decode), as: A.self) else {
      assertionFailure("The accessibility API returned no error yet casting failed. This shouldn't happen.")
      throw .attributeUnsupported
    }
    return value
  }

  public func getAttributeValueCount(element: UIElement, attribute: String) throws(AXClientError) -> Int {
    var count: CFIndex = 0
    let result = getAttributeValueCount(element: element, attribute: attribute as CFString, count: &count)
    guard result == .success else { throw AXClientError(axError: result) }
    return Int(count)
  }

  public func attributeValues(element: UIElement, attribute: String, index: Int, maxValues: Int) throws(AXClientError) -> [Any]? {
    var values: CFArray?
    let result = attributeValues(
      element: element,
      attribute: attribute as CFString,
      index: CFIndex(index),
      maxValues: CFIndex(maxValues),
      values: &values,
    )
    guard result == .success else { throw AXClientError(axError: result) }
    return values as? [Any]
  }

  public func parameterizedAttributeNames(element: UIElement) throws(AXClientError) -> [String] {
    var names: CFArray?
    let result = parameterizedAttributeNames(element: element, names: &names)
    guard result == .success else { throw AXClientError(axError: result) }
    return ((names as? [CFString]) as? [String]) ?? []
  }

  public func parameterizedAttributeValue<A>(
    element: UIElement,
    attribute: String,
    parameter: Any,
  ) throws(AXClientError) -> A {
    var value: CFTypeRef?
    let result = parameterizedAttributeValue(
      element: element,
      parameterizedAttribute: attribute as CFString,
      parameter: encode(parameter),
      result: &value,
    )
    guard result == .success else { throw AXClientError(axError: result) }
    guard let value = cast(value.map(decode), as: A.self) else {
      assertionFailure("The accessibility API returned no error yet casting failed. This shouldn't happen.")
      throw .attributeUnsupported
    }
    return value
  }

  public func isAttributeSettable<T>(element: UIElement, attribute: Attribute<T>) throws(AXClientError) -> Bool {
    var settable = DarwinBoolean(false)
    let result = isAttributeSettable(element: element, attribute: attribute.name as CFString, settable: &settable)
    guard result == .success else { throw AXClientError(axError: result) }
    return settable.boolValue
  }

  public func setAttributeValue<A>(element: UIElement, attribute: Attribute<A>, value: A) throws(AXClientError) {
    let result = setAttributeValue(element: element, attribute: attribute.name as CFString, value: encode(value))
    guard result == .success else { throw AXClientError(axError: result) }
  }

  /// Get multiple attributes in one call.
  ///
  /// Inspired by Defaults' variadic API style:
  /// https://github.com/sindresorhus/Defaults/blob/9.0.6/Sources/Defaults/Defaults.swift#L310
  ///
  /// - Parameter attributes: Attributes to fetch.
  /// - Parameter stopOnError: Whether AX should stop copying values on the first error.
  public func attributeValue<each Value>(
    element: UIElement,
    for attributes: repeat Attribute<each Value>,
    stopOnError: Bool = false,
  ) throws(AXClientError) -> (repeat (each Value)?) {
    var attributeNames = [String]()
    for attribute in repeat (each attributes) {
      attributeNames.append(attribute.name)
    }

    let results = try multipleAttributeValues(
      element: element,
      for: attributeNames,
      stopOnError: stopOnError,
    )

    func castValues() -> (repeat (each Value)?) {
      var iterator = results.makeIterator()
      return (repeat cast(iterator.next() ?? nil, as: (each Value).self))
    }

    return castValues()
  }

  public func actionNames(element: UIElement) throws -> [String] {
    var names: CFArray?
    let result = actionNames(element: element, names: &names)
    guard result == .success, let cfArray = names as? [CFString] else { throw AXClientError(axError: result) }
    return cfArray.map { $0 as String }
  }

  public func actionDescription(element: UIElement, action: Action) throws(AXClientError) -> String? {
    var description: CFString?
    let result = actionDescription(element: element, action: action.rawValue as CFString, description: &description)
    guard result == .success else { throw AXClientError(axError: result) }
    return description as? String
  }

  public func performAction(element: UIElement, action: Action) throws(AXClientError) {
    let result = performAction(element: element, action: action.rawValue as CFString)
    guard result == .success else { throw AXClientError(axError: result) }
  }

  public func elementAtPosition(application: UIElement, x: Float, y: Float) throws -> UIElement? {
    var element: UIElement?
    let result = elementAtPosition(application: application, x: x, y: y, element: &element)
    guard result == .success else { throw AXClientError(axError: result) }
    return element
  }

  public func getPid(element: UIElement) throws -> pid_t {
    var pid: pid_t = 0
    let result = getPid(element: element, pid: &pid)
    guard result == .success else { throw AXClientError(axError: result) }
    return pid
  }

  public func getWindowID(of element: UIElement) throws(AXClientError) -> CGWindowID {
    var wid = CGWindowID()
    let result = _getWindow(element, &wid)
    guard result == .success else { throw AXClientError(axError: result) }
    if wid == kCGNullWindowID { }
    // https://github.com/lwouis/alt-tab-macos/blob/b325cc75c02ea6685e9adef93e49a8a1700062fb/src/logic/Windows.swift#L320
    if wid == CGWindowID(bitPattern: -1) { }
    return wid
  }

  // MARK: Private

  private func multipleAttributeValues(
    element: UIElement,
    for attributes: [String],
    stopOnError: Bool = false,
  ) throws(AXClientError) -> [Any?] {
    let options: AXCopyMultipleAttributeOptions = stopOnError ? .stopOnError : []

    var values: CFArray?

    let result = multipleAttributeValues(element: element, attributes: attributes as CFArray, options: options, values: &values)
    guard result == .success else { throw AXClientError(axError: result) }

    let transformed: [Any?]
    if let values {
      transformed = (values as [AnyObject]).map(decode)
    } else {
      assertionFailure("Accessibility API reported no errors but copied value is nil")
      transformed = Array(repeating: nil, count: attributes.count)
    }
    return transformed
  }

  private func decode(_ value: AnyObject) -> Any {
    if CFGetTypeID(value) == getAXValueTypeID() {
      guard let castValue = value as? UIElementValue else {
        assertionFailure("Expected value with AX value type ID to be UIElementValue")
        return value
      }
      switch getAXValueType(castValue) {
      case .cgPoint:
        var defaultValue = CGPoint()
        let result = getAXValueValue(castValue, .cgPoint, &defaultValue)
        assert(result)
        return defaultValue

      case .cgRect:
        var defaultValue = CGRect()
        let result = getAXValueValue(castValue, .cgRect, &defaultValue)
        assert(result)
        return defaultValue

      case .cgSize:
        var defaultValue = CGSize()
        let result = getAXValueValue(castValue, .cgSize, &defaultValue)
        assert(result)
        return defaultValue

      case .cfRange:
        var defaultValue = CFRange()
        let result = getAXValueValue(castValue, .cfRange, &defaultValue)
        assert(result)
        return defaultValue

      case .axError:
        var defaultValue = AXError.success
        let result = getAXValueValue(castValue, .axError, &defaultValue)
        assert(result)
        return defaultValue

      case .illegal:
        fallthrough

      @unknown default:
        assertionFailure("Received an unsupported AX value type")
        return value
      }
    } else {
      return value
    }
  }

  private func cast<A>(_ value: Any?, as type: A.Type) -> A? {
    if type == MenuItemModifiers.self {
      switch value {
      case let value as NSNumber:
        return MenuItemModifiers(rawValue: value.uint32Value) as? A
      default:
        break
      }
    }
    return value as? A
  }

  private func encode(_ value: Any) -> AnyObject {
    switch value {
    case var value as CFRange:
      guard let rangeValue = createAXValue(.cfRange, &value) else { break }
      return rangeValue as AnyObject

    case var value as CGPoint:
      guard let pointValue = createAXValue(.cgPoint, &value) else { break }
      return pointValue as AnyObject

    case var value as CGRect:
      guard let rectValue = createAXValue(.cgRect, &value) else { break }
      return rectValue as AnyObject

    case var value as CGSize:
      guard let sizeValue = createAXValue(.cgSize, &value) else { break }
      return sizeValue as AnyObject

    default:
      break
    }
    return value as AnyObject // must be an object to pass to AX
  }

}
