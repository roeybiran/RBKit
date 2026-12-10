@preconcurrency import Carbon

public struct CFMachPortClientLive: CFMachPortClientProtocol {
  public init() { }

  public typealias MachPort = CFMachPort
  public typealias RunLoopSource = CFRunLoopSource

  public func invalidate(machPort: MachPort) {
    CFMachPortInvalidate(machPort)
  }

  public func createRunLoopSource(port: MachPort, order: CFIndex) -> RunLoopSource {
    CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, order)
  }

}
