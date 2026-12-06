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

  deinit {
    accessibilityObserverTask?.cancel()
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

  @Dependency(\.distributedNotificationCenterClient) var distributedNotificationCenterClient

  var activeTaps = [ID: ActiveTap]()
  var pendingTaps = [ID: PendingTap]()
  var accessibilityObserverTask: Task<Void, Never>?

  let cgEventClient: EventClient
  let cfMachPortClient: MachPortClient
  let cfRunLoopClient: RunLoopClient

  func add(
    id: ID,
    eventsOfInterest: [CGEventType],
    place: CGEventTapPlacement = .headInsertEventTap,
    clientCallback: @escaping EventTapManagerClient.Callback,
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
      startObservingAccessibilityIfNeeded()
    }
  }

  func remove(id: ID) {
    if pendingTaps.removeValue(forKey: id) != nil, pendingTaps.isEmpty {
      stopObservingAccessibility()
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

  private static var accessibilityNotificationName: Notification.Name {
    Notification.Name("com.apple.accessibility.api")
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

    let cgEventClient = cgEventClient
    box.eventHandler = { _, type, event in
      if type == .tapDisabledByTimeout {
        cgEventClient.setEnabled(tap: machPort, isEnabled: true)
        return Unmanaged.passUnretained(event)
      }
      return clientCallback(type, event).map { returned in
        returned === event ? Unmanaged.passUnretained(returned) : Unmanaged.passRetained(returned)
      }
    }

    let runLoopSource = cfMachPortClient.createRunLoopSource(port: machPort, order: 0)
    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    cfRunLoopClient.addSource(runLoop: runLoop, source: runLoopSource, mode: runLoopMode)
    if !isEnabled {
      cgEventClient.setEnabled(tap: machPort, isEnabled: false)
    }
    activeTaps[id] = .init(box: box, machPort: machPort, runLoop: runLoop, runLoopSource: runLoopSource)
    return true
  }

  private func startObservingAccessibilityIfNeeded() {
    guard accessibilityObserverTask == nil else { return }
    let notifications = distributedNotificationCenterClient.notifications(Self.accessibilityNotificationName)
    accessibilityObserverTask = Task { [weak self] in
      for await _ in notifications {
        guard !Task.isCancelled, let self else { return }
        await retryPendingTaps()
      }
    }
  }

  private func stopObservingAccessibility() {
    accessibilityObserverTask?.cancel()
    accessibilityObserverTask = nil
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
      stopObservingAccessibility()
    }
  }

}
