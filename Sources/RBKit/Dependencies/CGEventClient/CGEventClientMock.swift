@preconcurrency import Carbon

public final class CGEventClientMock: CGEventClientProtocol {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public typealias MachPort = MachPortMock

  public nonisolated(unsafe) var _createEventTap: (
    _ tap: CGEventTapLocation,
    _ place: CGEventTapPlacement,
    _ options: CGEventTapOptions,
    _ eventsOfInterest: CGEventMask,
    _ userInfo: UnsafeMutableRawPointer?,
  ) -> MachPort? = { _, _, _, _, _ in nil }

  public nonisolated(unsafe) var _getEnabled: (_ tap: MachPort) -> Bool = { _ in false }

  public nonisolated(unsafe) var _setEnabled: (_ tap: MachPort, _ isEnabled: Bool) -> Void = { _, _ in }

  public nonisolated(unsafe) var _post: (_ event: CGEvent, _ tap: CGEventTapLocation) -> Void = { _, _ in }

  public nonisolated(unsafe) var _postToPid: (_ event: CGEvent, _ pid: pid_t) -> Void = { _, _ in }

  public func createEventTap(
    tap: CGEventTapLocation,
    place: CGEventTapPlacement,
    options: CGEventTapOptions,
    eventsOfInterest: CGEventMask,
    userInfo: UnsafeMutableRawPointer?,
  ) -> MachPort? {
    _createEventTap(tap, place, options, eventsOfInterest, userInfo)
  }

  public func getEnabled(tap: MachPort) -> Bool {
    _getEnabled(tap)
  }

  public func setEnabled(tap: MachPort, isEnabled: Bool) {
    _setEnabled(tap, isEnabled)
  }

  public func post(event: CGEvent, tap: CGEventTapLocation) {
    _post(event, tap)
  }

  public func postToPid(event: CGEvent, pid: pid_t) {
    _postToPid(event, pid)
  }

}
