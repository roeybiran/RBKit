@preconcurrency import CoreFoundation
import Dependencies
import DependenciesMacros
import Foundation

// MARK: - CFMessagePortClient

@DependencyClient
public struct CFMessagePortClient: Sendable {
  public var createLocal: @Sendable (
    _ allocator: CFAllocator?,
    _ name: CFString?,
    _ callout: CFMessagePortCallBack?,
    _ context: UnsafeMutablePointer<CFMessagePortContext>?,
    _ shouldFreeInfo: UnsafeMutablePointer<DarwinBoolean>?,
  ) -> CFMessagePort? = { _, _, _, _, _ in nil }

  public var createRemote: @Sendable (
    _ allocator: CFAllocator?,
    _ name: CFString?,
  ) -> CFMessagePort? = { _, _ in nil }

  public var setDispatchQueue: @Sendable (
    _ ms: CFMessagePort?,
    _ queue: DispatchQueue?,
  ) -> Void = { _, _ in }

  public var sendRequest: @Sendable (
    _ remote: CFMessagePort?,
    _ msgid: Int32,
    _ data: CFData?,
    _ sendTimeout: CFTimeInterval,
    _ rcvTimeout: CFTimeInterval,
    _ replyMode: CFString?,
    _ returnData: UnsafeMutablePointer<Unmanaged<CFData>?>?,
  ) -> Int32 = { _, _, _, _, _, _, _ in kCFMessagePortIsInvalid }

  public var invalidate: @Sendable (_ ms: CFMessagePort?) -> Void = { _ in }
}

// MARK: DependencyKey

extension CFMessagePortClient: DependencyKey {
  public static let liveValue = Self(
    createLocal: { CFMessagePortCreateLocal($0, $1, $2, $3, $4) },
    createRemote: { CFMessagePortCreateRemote($0, $1) },
    setDispatchQueue: { CFMessagePortSetDispatchQueue($0, $1) },
    sendRequest: { CFMessagePortSendRequest($0, $1, $2, $3, $4, $5, $6) },
    invalidate: { CFMessagePortInvalidate($0) },
  )

  public static let testValue = Self()
}

extension DependencyValues {
  public var cfMessagePortClient: CFMessagePortClient {
    get { self[CFMessagePortClient.self] }
    set { self[CFMessagePortClient.self] = newValue }
  }
}
