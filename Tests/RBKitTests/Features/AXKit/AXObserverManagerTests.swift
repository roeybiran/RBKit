import ApplicationServices
import Foundation
import Testing
@testable import RBKit

@Suite
@MainActor
struct `AXObserverManager Tests` {

  @Test
  func `createObserver, with valid pid, should create observer`() async throws {
    nonisolated(unsafe) var didCreateObserver = false
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()
    let pid: pid_t = 12345
    let expectedObserver = ObserverMock(id: "test-observer-123")

    mockClient._observerCreate = { receivedPid, _, outObserver in
      #expect(receivedPid == pid)
      outObserver.pointee = expectedObserver
      didCreateObserver = true
      return .success
    }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)
    try await manager.createObserver(process: pid)

    #expect(didCreateObserver == true)
  }

  @Test
  func `createObserver, with AXError, should throw`() async {
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()

    mockClient._observerCreate = { _, _, _ in .failure }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)

    do {
      try await manager.createObserver(process: 12345)
      Issue.record("Expected createObserver(process:) to throw")
    } catch {
      #expect(error == .failure)
    }
  }

  @Test
  func `createObserver, with success but nil observer, should throw unknown`() async {
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()

    mockClient._observerCreate = { _, _, outObserver in
      outObserver.pointee = nil // Success but nil observer
      return .success
    }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)

    do {
      try await manager.createObserver(process: 12345)
      Issue.record("Expected createObserver(process:) to throw")
    } catch {
      #expect(error == .unknown)
    }
  }

  @Test
  func `notifications, with valid pid, should create observer and return stream`() async throws {
    nonisolated(unsafe) var didCreateObserver = false
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()
    let pid: pid_t = 12345
    let expectedObserver = ObserverMock(id: "test-observer-123")

    mockClient._observerCreate = { receivedPid, _, outObserver in
      #expect(receivedPid == pid)
      outObserver.pointee = expectedObserver
      didCreateObserver = true
      return .success
    }
    mockClient._observerGetRunLoopSource = { _ in RunLoopSourceMock() }
    mockRunLoopClient._getCurrent = { CFRunLoopGetCurrent() }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)
    try await manager.createObserver(process: pid)
    let stream = await manager.notifications(for: pid)

    #expect(didCreateObserver == true)

    // Cancel the stream to clean up
    let task = Task {
      for try await _ in stream {
        break
      }
    }
    task.cancel()
    try? await task.value
  }

  @Test
  func `notifications, without created observer, should assert`() async {
    await #expect(processExitsWith: .failure) {
      let mockClient = AXClientMock()
      let mockRunLoopClient = CFRunLoopClientMock()
      let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)
      _ = await manager.notifications(for: 12345)
    }
  }

  @Test
  func `notifications, with success but nil observer, should throw on createObserver`() async {
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()

    mockClient._observerCreate = { _, _, outObserver in
      outObserver.pointee = nil
      return .success
    }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)

    do {
      try await manager.createObserver(process: 12345)
      Issue.record("Expected createObserver(process:) to throw")
    } catch {
      #expect(error == .unknown)
    }
  }

  @Test
  func `add, with valid notification, should add notification to observer`() async throws {
    nonisolated(unsafe) var didAddNotification = false
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()
    let pid: pid_t = 12345
    let expectedObserver = ObserverMock(id: "test-observer-123")
    let element = UIElementMock()
    let notification = AXNotification.titleChanged

    mockClient._observerCreate = { _, _, outObserver in
      outObserver.pointee = expectedObserver
      return .success
    }
    mockClient._observerAddNotification = { observer, receivedElement, receivedNotification in
      #expect(observer == expectedObserver)
      #expect(receivedElement === element)
      #expect(receivedNotification == notification.rawValue as CFString)
      didAddNotification = true
      return .success
    }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)
    try await manager.createObserver(process: pid)

    try await manager.add(notification: notification, to: pid, element: element)
    #expect(didAddNotification == true)
  }

  @Test
  func `add, with unknown process, should throw`() async {
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()
    let element = UIElementMock()
    let notification = AXNotification.titleChanged

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)

    do {
      try await manager.add(notification: notification, to: 12345, element: element)
      Issue.record("Expected add(notification:to:element:) to throw")
    } catch {
      #expect(error == .unknown)
    }
  }

  @Test
  func `add, with AXError, should propagate error`() async throws {
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()
    let pid: pid_t = 12345
    let element = UIElementMock()

    mockClient._observerCreate = { _, _, outObserver in
      outObserver.pointee = ObserverMock(id: "obs")
      return .success
    }
    mockClient._observerAddNotification = { _, _, _ in .cannotComplete }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)
    try await manager.createObserver(process: pid)

    do {
      try await manager.add(notification: .titleChanged, to: pid, element: element)
      Issue.record("Expected add(notification:to:element:) to throw")
    } catch {
      #expect(error == .cannotComplete)
    }
  }

  @Test
  func `add, blocked for one process, does not block observer operations for another process`() async throws {
    let mockClient = AXClientMock()
    let mockRunLoopClient = CFRunLoopClientMock()
    let (pid1Started, pid1StartedCont) = AsyncStream<Void>.makeStream()
    let releasePID1 = DispatchSemaphore(value: 0)
    let elem1 = UIElementMock(id: "elem-1")
    let elem2 = UIElementMock(id: "elem-2")

    mockClient._observerCreate = { pid, _, outObserver in
      outObserver.pointee = ObserverMock(id: "obs-\(pid)")
      return .success
    }
    mockClient._observerAddNotification = { _, element, _ in
      if element.id == "elem-1" {
        pid1StartedCont.yield(())
        releasePID1.wait()
      }
      return .success
    }

    let manager = AXObserverManager(client: mockClient, runLoopClient: mockRunLoopClient)
    try await manager.createObserver(process: 1)

    let blockedTask = Task {
      try await manager.add(notification: .titleChanged, to: 1, element: elem1)
    }
    defer { releasePID1.signal() }
    for await _ in pid1Started {
      break
    }

    try await manager.createObserver(process: 2)
    try await manager.add(notification: .titleChanged, to: 2, element: elem2)

    releasePID1.signal()
    try await blockedTask.value
  }
}
