@preconcurrency import Carbon
import Dependencies
import Foundation

actor EventTapManager<
  EventClient: CGEventClientProtocol,
  MachPortClient: CFMachPortClientProtocol,
  RunLoopClient: CFRunLoopClientProtocol,
> where
  EventClient.MachPort == MachPortClient.MachPort,
  MachPortClient.RunLoopSource == RunLoopClient.RunLoopSource
{

  // MARK: Lifecycle

  init(
    cgEventClient: EventClient,
    cfMachPortClient: MachPortClient,
    cfRunLoopClient: RunLoopClient,
  ) {
    self.cgEventClient = cgEventClient
    self.cfMachPortClient = cfMachPortClient
    self.cfRunLoopClient = cfRunLoopClient
  }

  isolated deinit {
    retryTask?.cancel()
    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    for activeTap in activeTaps.values {
      cfRunLoopClient.removeSource(runLoop: activeTap.runLoop, source: activeTap.runLoopSource, mode: runLoopMode)
      cfMachPortClient.invalidate(machPort: activeTap.machPort)
    }
  }

  // MARK: Internal

  typealias ID = EventTapManagerClient.ID

  struct ActiveTap {
    var box: BoxedEventHandler
    var machPort: EventClient.MachPort
    var runLoop: RunLoopClient.RunLoop
    var runLoopSource: MachPortClient.RunLoopSource
  }

  struct PendingTap {
    let eventsOfInterest: [CGEventType]
    let place: CGEventTapPlacement
    let clientCallback: EventTapManagerClient.Callback
    var isEnabled = true
  }

  @Dependency(\.continuousClock) var continuousClock

  var activeTaps = [ID: ActiveTap]()
  var pendingTaps = [ID: PendingTap]()
  var retryTask: Task<Void, Never>?

  let cgEventClient: EventClient
  let cfMachPortClient: MachPortClient
  let cfRunLoopClient: RunLoopClient

  func hasActiveTap(id: ID) -> Bool {
    activeTaps[id] != nil
  }

  func hasPendingTap(id: ID) -> Bool {
    pendingTaps[id] != nil
  }

  func add(
    id: ID,
    eventsOfInterest: [CGEventType],
    place: CGEventTapPlacement = .headInsertEventTap,
    clientCallback: sending @escaping EventTapManagerClient.Callback,
  ) {
    guard activeTaps[id] == nil, pendingTaps[id] == nil else { return }

    let installed = installTap(
      id: id,
      eventsOfInterest: eventsOfInterest,
      place: place,
      clientCallback: clientCallback,
      isEnabled: true,
    )
    if !installed {
      pendingTaps[id] = PendingTap(
        eventsOfInterest: eventsOfInterest,
        place: place,
        clientCallback: clientCallback,
      )
      startRetryingPendingTapsIfNeeded()
    }
  }

  func remove(id: ID) {
    if pendingTaps.removeValue(forKey: id) != nil, pendingTaps.isEmpty {
      stopRetryingPendingTaps()
    }

    guard let activeTap = activeTaps.removeValue(forKey: id) else { return }

    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    cfRunLoopClient.removeSource(runLoop: activeTap.runLoop, source: activeTap.runLoopSource, mode: runLoopMode)
    cfMachPortClient.invalidate(machPort: activeTap.machPort)
  }

  func setIsEnabled(id: ID, _ enabled: Bool) {
    if pendingTaps[id] != nil {
      pendingTaps[id]?.isEnabled = enabled
      return
    }

    guard let machPort = activeTaps[id]?.machPort else {
      assertionFailure("Expected event tap for id '\(id)' to exist before setting enabled state.")
      return
    }
    cgEventClient.setEnabled(tap: machPort, isEnabled: enabled)
  }

  // MARK: Private

  private static var retryInterval: Duration {
    .seconds(1)
  }

  private static func makeEventHandler(
    cgEventClient: EventClient,
    machPort: EventClient.MachPort,
    clientCallback: @escaping EventTapManagerClient.Callback,
  ) -> (_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    { _, type, event in
      if type == .tapDisabledByTimeout {
        cgEventClient.setEnabled(tap: machPort, isEnabled: true)
        return Unmanaged.passUnretained(event)
      }
      return clientCallback(type, event).map { returned in
        returned === event ? Unmanaged.passUnretained(returned) : Unmanaged.passRetained(returned)
      }
    }
  }

  @discardableResult
  private func installTap(
    id: ID,
    eventsOfInterest: [CGEventType],
    place: CGEventTapPlacement,
    clientCallback: @escaping EventTapManagerClient.Callback,
    isEnabled: Bool,
  ) -> Bool {
    let eventsOfInterestMask = (eventsOfInterest + [.tapDisabledByTimeout, .tapDisabledByUserInput])
      .map { 1 << $0.rawValue }
      .reduce(CGEventMask(), |)

    let box = BoxedEventHandler()
    let machPort = cgEventClient.createEventTap(
      tap: .cgSessionEventTap,
      place: place,
      options: .defaultTap,
      eventsOfInterest: eventsOfInterestMask,
      userInfo: UnsafeMutableRawPointer(Unmanaged.passUnretained(box).toOpaque()),
    )

    guard let machPort else { return false }
    guard let runLoop = cfRunLoopClient.getCurrent() else {
      cfMachPortClient.invalidate(machPort: machPort)
      return false
    }

    box.eventHandler = Self.makeEventHandler(
      cgEventClient: cgEventClient,
      machPort: machPort,
      clientCallback: clientCallback,
    )

    let runLoopSource = cfMachPortClient.createRunLoopSource(port: machPort, order: 0)
    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    cfRunLoopClient.addSource(runLoop: runLoop, source: runLoopSource, mode: runLoopMode)
    if !isEnabled {
      cgEventClient.setEnabled(tap: machPort, isEnabled: false)
    }
    activeTaps[id] = ActiveTap(box: box, machPort: machPort, runLoop: runLoop, runLoopSource: runLoopSource)
    return true
  }

  private func startRetryingPendingTapsIfNeeded() {
    guard retryTask == nil else { return }
    let clock = continuousClock
    retryTask = Task { [weak self] in
      for await _ in clock.timer(interval: Self.retryInterval) {
        guard !Task.isCancelled, let self else { return }
        await retryPendingTaps()
      }
    }
  }

  private func stopRetryingPendingTaps() {
    retryTask?.cancel()
    retryTask = nil
  }

  private func retryPendingTaps() {
    for (id, pending) in pendingTaps {
      let installed = installTap(
        id: id,
        eventsOfInterest: pending.eventsOfInterest,
        place: pending.place,
        clientCallback: pending.clientCallback,
        isEnabled: pending.isEnabled,
      )
      if installed {
        pendingTaps.removeValue(forKey: id)
      }
    }

    if pendingTaps.isEmpty {
      stopRetryingPendingTaps()
    }
  }

}
