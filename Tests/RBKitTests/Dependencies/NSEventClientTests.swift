import AppKit
import Foundation
import RBKit
import RBKitTestSupport
import Testing

@MainActor
struct NSEventClientTests {
  @Test
  func `globalEvents yields events from addGlobalMonitor and removes monitor on termination`() async {
    let expectedID = EventMonitorID()
    var capturedMask: NSEvent.EventTypeMask?
    var capturedHandler: (@MainActor @Sendable (NSEventValue) -> Void)?
    var removedID: EventMonitorID?

    var client = NSEventClient()
    client.addGlobalMonitor = { mask, handler in
      capturedMask = mask
      capturedHandler = handler
      return expectedID
    }
    client.removeMonitor = { id in
      removedID = id
    }

    let stream = client.globalEvents(mask: [.keyDown])
    #expect(capturedMask == [.keyDown])

    let event = NSEventValue(nsEvent: NSEvent.Mock())
    capturedHandler?(event)

    var iterator = stream.makeAsyncIterator()
    let received = await iterator.next()
    #expect(received == event)

    let consumer = Task {
      for await _ in stream { }
    }
    consumer.cancel()
    await consumer.value
    await Task.yield()

    #expect(removedID == expectedID)
  }
}
