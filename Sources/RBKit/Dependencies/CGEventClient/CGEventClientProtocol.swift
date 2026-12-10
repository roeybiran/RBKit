@preconcurrency import Carbon

public protocol CGEventClientProtocol: Sendable {
  associatedtype MachPort: Hashable & Sendable

  func createEventTap(
    tap: CGEventTapLocation,
    place: CGEventTapPlacement,
    options: CGEventTapOptions,
    eventsOfInterest: CGEventMask,
    userInfo: UnsafeMutableRawPointer?,
  ) -> MachPort?

  func getEnabled(tap: MachPort) -> Bool
  func setEnabled(tap: MachPort, isEnabled: Bool)
  func post(event: CGEvent, tap: CGEventTapLocation)
  func postToPid(event: CGEvent, pid: pid_t)
}
