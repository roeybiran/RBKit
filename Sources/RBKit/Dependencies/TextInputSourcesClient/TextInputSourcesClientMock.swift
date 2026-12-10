@preconcurrency import Carbon
import Foundation

// MARK: - TextInputSourcesClientMock

public final class TextInputSourcesClientMock: TextInputSourcesClientProtocol {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public typealias InputSourceRef = TextInputSourceMock

  public nonisolated(unsafe) var _TISGetInputSourceProperty: (
    _ inputSource: InputSourceRef,
    _ propertyKey: CFString,
  ) -> UnsafeMutableRawPointer? = { _, _ in nil }

  public nonisolated(unsafe) var _TISCreateInputSourceList: (
    _ properties: CFDictionary,
    _ includeAllInstalled: Bool,
  ) -> [InputSourceRef] = { _, _ in [] }

  public nonisolated(unsafe) var _TISCopyCurrentKeyboardInputSource: () -> InputSourceRef? = { nil }

  public nonisolated(unsafe) var _TISSelectInputSource: (_ inputSource: InputSourceRef) -> OSStatus = { _ in noErr }

  public func TISGetInputSourceProperty(
    _ inputSource: InputSourceRef,
    _ propertyKey: CFString,
  ) -> UnsafeMutableRawPointer? {
    _TISGetInputSourceProperty(inputSource, propertyKey)
  }

  public func TISCreateInputSourceList(_ properties: CFDictionary, _ includeAllInstalled: Bool) -> [InputSourceRef] {
    _TISCreateInputSourceList(properties, includeAllInstalled)
  }

  public func TISCopyCurrentKeyboardInputSource() -> InputSourceRef? {
    _TISCopyCurrentKeyboardInputSource()
  }

  public func TISSelectInputSource(_ inputSource: InputSourceRef) -> OSStatus {
    _TISSelectInputSource(inputSource)
  }
}
