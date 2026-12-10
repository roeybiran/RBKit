@preconcurrency import Carbon

public protocol CFMachPortClientProtocol: Sendable {
  associatedtype MachPort: Hashable & Sendable
  associatedtype RunLoopSource: Hashable & Sendable

  func invalidate(machPort: MachPort)
  func createRunLoopSource(port: MachPort, order: CFIndex) -> RunLoopSource
}
