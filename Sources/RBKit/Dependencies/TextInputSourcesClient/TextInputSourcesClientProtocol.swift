@preconcurrency import Carbon

// MARK: - TextInputSourcesClientProtocol

public protocol TextInputSourcesClientProtocol: Sendable {
  associatedtype InputSourceRef: Hashable & Sendable

  func TISGetInputSourceProperty(_ inputSource: InputSourceRef, _ propertyKey: CFString) -> UnsafeMutableRawPointer?
  func TISCreateInputSourceList(_ properties: CFDictionary, _ includeAllInstalled: Bool) -> [InputSourceRef]
  func TISCopyCurrentKeyboardInputSource() -> InputSourceRef?
  func TISSelectInputSource(_ inputSource: InputSourceRef) -> OSStatus
}
