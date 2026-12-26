import Carbon
import Dependencies
import DependenciesMacros
import Foundation

private let log = RBLogger("SymbolicHotKeysClient")

// MARK: - SymbolicHotKeysClient

@DependencyClient
public struct SymbolicHotKeysClient: Sendable {
  public var copySymbolicHotKeys: @Sendable () -> (Unmanaged<CFArray>?, OSStatus) = { (nil, 0) }
}

extension SymbolicHotKeysClient {
  public func isConflicting(key: Key, modifiers: Modifiers) -> Bool {
    let (hotKeysUnmanaged, status) = copySymbolicHotKeys()
    if status != noErr {
      log.os.error("Error getting system hot keys, status: \(status, privacy: .public)")
      return false
    }

    let systemHotKeys = (hotKeysUnmanaged?.takeRetainedValue() as? [[String: Any]]) ?? []
    return systemHotKeys.contains { systemHotKey in
      guard
        (systemHotKey[kHISymbolicHotKeyEnabled] as? Bool) == true,
        let carbonKeyCode = systemHotKey[kHISymbolicHotKeyCode] as? Int,
        let systemKey = Key(rawValue: carbonKeyCode),
        let carbonModifiers = systemHotKey[kHISymbolicHotKeyModifiers] as? Int
      else {
        return false
      }

      let systemModifiers = Modifiers(carbon: carbonModifiers)
      return key == systemKey && modifiers == systemModifiers
    }
  }
}

extension SymbolicHotKeysClient {
  public static let liveValue = Self(
    copySymbolicHotKeys: {
      var hotKeysUnmanaged: Unmanaged<CFArray>?
      let status = CopySymbolicHotKeys(&hotKeysUnmanaged)
      return (hotKeysUnmanaged, status)
    }
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: SymbolicHotKeysClient.liveValue)
  public var symbolicHotKeysClient = SymbolicHotKeysClient()
}
