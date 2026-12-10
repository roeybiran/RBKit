@preconcurrency import Carbon
import Foundation

// MARK: - TextInputSourcesClientLive

public struct TextInputSourcesClientLive: TextInputSourcesClientProtocol {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public typealias InputSourceRef = TISInputSource

  public func TISGetInputSourceProperty(
    _ inputSource: InputSourceRef,
    _ propertyKey: CFString,
  ) -> UnsafeMutableRawPointer? {
    Carbon.TISGetInputSourceProperty(inputSource, propertyKey)
  }

  public func TISCreateInputSourceList(_ properties: CFDictionary, _ includeAllInstalled: Bool) -> [InputSourceRef] {
    Carbon.TISCreateInputSourceList(properties, includeAllInstalled)?.takeRetainedValue() as? [InputSourceRef] ?? []
  }

  public func TISCopyCurrentKeyboardInputSource() -> InputSourceRef? {
    Carbon.TISCopyCurrentKeyboardInputSource()?.takeRetainedValue()
  }

  public func TISSelectInputSource(_ inputSource: InputSourceRef) -> OSStatus {
    Carbon.TISSelectInputSource(inputSource)
  }
}
