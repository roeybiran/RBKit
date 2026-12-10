@preconcurrency import Carbon

public struct CGEventClientLive: CGEventClientProtocol {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public typealias MachPort = CFMachPort

  public func createEventTap(
    tap: CGEventTapLocation,
    place: CGEventTapPlacement,
    options: CGEventTapOptions,
    eventsOfInterest: CGEventMask,
    userInfo: UnsafeMutableRawPointer?,
  ) -> MachPort? {
    CGEvent.tapCreate(
      tap: tap,
      place: place,
      options: options,
      eventsOfInterest: eventsOfInterest,
      callback: { proxy, type, event, refcon in
        guard let refcon else { return nil }
        let box = Unmanaged<BoxedEventHandler>.fromOpaque(refcon).takeUnretainedValue()
        return box.eventHandler(proxy, type, event)
      },
      userInfo: userInfo,
    )
  }

  public func getEnabled(tap: MachPort) -> Bool {
    CGEvent.tapIsEnabled(tap: tap)
  }

  public func setEnabled(tap: MachPort, isEnabled: Bool) {
    CGEvent.tapEnable(tap: tap, enable: isEnabled)
  }

  public func post(event: CGEvent, tap: CGEventTapLocation) {
    event.post(tap: tap)
  }

  public func postToPid(event: CGEvent, pid: pid_t) {
    event.postToPid(pid)
  }

}
