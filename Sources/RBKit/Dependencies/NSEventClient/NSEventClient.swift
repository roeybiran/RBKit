@preconcurrency
import AppKit
import Dependencies
import DependenciesMacros
import Foundation

// MARK: - NSEventClient

@DependencyClient
public struct NSEventClient: Sendable {
  public var keyRepeatDelay: @MainActor @Sendable () -> TimeInterval = { .zero }
  public var keyRepeatInterval: @MainActor @Sendable () -> TimeInterval = { .zero }
  public var mouseLocation: @MainActor @Sendable () -> NSPoint = { .zero }
  public var pressedMouseButtons: @MainActor @Sendable () -> Int = { 0 }

  public var addGlobalMonitor:
    @MainActor @Sendable (
      _ mask: NSEvent.EventTypeMask,
      _ handler: @escaping @MainActor @Sendable (NSEventValue) -> Void,
    ) -> EventMonitorID = { _, _ in EventMonitorID() }

  public var addLocalMonitor:
    @MainActor @Sendable (
      _ mask: NSEvent.EventTypeMask,
      _ handler: @escaping @MainActor @Sendable (NSEvent) -> NSEvent?,
    ) -> EventMonitorID = { _, _ in EventMonitorID() }

  public var removeMonitor:
    @MainActor @Sendable (_ id: EventMonitorID) -> Void = { _ in }
}

extension NSEventClient {

  // MARK: Public

  public static let liveValue = Self(
    keyRepeatDelay: { NSEvent.keyRepeatDelay },
    keyRepeatInterval: { NSEvent.keyRepeatInterval },
    mouseLocation: { NSEvent.mouseLocation },
    pressedMouseButtons: { NSEvent.pressedMouseButtons },
    addGlobalMonitor: { mask, handler in
      let id = EventMonitorID()
      let monitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { event in
        handler(NSEventValue(nsEvent: event))
      }
      monitors[id] = monitor
      return id
    },
    addLocalMonitor: { mask, handler in
      let id = EventMonitorID()
      let monitor = NSEvent.addLocalMonitorForEvents(matching: mask) { event in
        handler(event)
      }
      monitors[id] = monitor
      return id
    },
    removeMonitor: { id in
      guard let monitor = monitors.removeValue(forKey: id) else {
        assertionFailure("Attempted to remove nonexistent NSEvent monitor: \(id)")
        return
      }
      NSEvent.removeMonitor(monitor)
    },
  )

  @MainActor
  public func globalEvents(mask: NSEvent.EventTypeMask) -> AsyncStream<NSEventValue> {
    let (stream, continuation) = AsyncStream.makeStream(of: NSEventValue.self)
    let id = addGlobalMonitor(mask: mask) { event in
      continuation.yield(event)
    }
    let removeMonitor = removeMonitor
    continuation.onTermination = { _ in
      Task { @MainActor in
        removeMonitor(id)
      }
    }
    return stream
  }

  // MARK: Private

  @MainActor private static var monitors = [UUID: Any]()

}

extension DependencyValues {
  @DependencyEntry(liveValue: NSEventClient.liveValue)
  public var nsEventClient = NSEventClient()
}
