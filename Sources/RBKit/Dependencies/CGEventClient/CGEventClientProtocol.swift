import Carbon

public protocol CGEventClientProtocol {
  associatedtype MachPort: AnyObject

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
