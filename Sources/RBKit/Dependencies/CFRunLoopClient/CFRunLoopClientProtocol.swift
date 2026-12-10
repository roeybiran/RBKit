@preconcurrency import CoreFoundation

public protocol CFRunLoopClientProtocol: Sendable {
  associatedtype RunLoop: Hashable & Sendable
  associatedtype RunLoopSource: Hashable & Sendable

  func getCurrent() -> RunLoop?
  func addSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode)
  func removeSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode)
}
