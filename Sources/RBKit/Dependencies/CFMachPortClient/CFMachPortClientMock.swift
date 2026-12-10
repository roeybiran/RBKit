@preconcurrency import Carbon

public final class CFMachPortClientMock: CFMachPortClientProtocol {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public typealias MachPort = MachPortMock
  public typealias RunLoopSource = RunLoopSourceMock

  public nonisolated(unsafe) var _invalidate: (_ machPort: MachPort) -> Void = { _ in }

  public nonisolated(unsafe) var _createRunLoopSource: (
    _ port: MachPort,
    _ order: CFIndex,
  ) -> RunLoopSource = { _, _ in RunLoopSource(id: "mock") }

  public func invalidate(machPort: MachPort) {
    _invalidate(machPort)
  }

  public func createRunLoopSource(port: MachPort, order: CFIndex) -> RunLoopSource {
    _createRunLoopSource(port, order)
  }

}
