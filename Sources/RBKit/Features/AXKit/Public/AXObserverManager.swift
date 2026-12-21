@preconcurrency import ApplicationServices
@preconcurrency import CoreFoundation
import Dependencies
import DependenciesMacros
import Foundation

public actor AXObserverManager<AXClient: AXClientProtocol, RunLoopClient: CFRunLoopClientProtocol>
  where AXClient.RunLoopSource == RunLoopClient.RunLoopSource
{

  // MARK: Lifecycle

  public init(client: AXClient, runLoopClient: RunLoopClient) {
    self.client = client
    self.runLoopClient = runLoopClient
  }

  isolated deinit {
    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    for observerData in observers.values {
      if let runLoop = observerData.runLoop, let source = observerData.runLoopSource {
        runLoopClient.removeSource(runLoop: runLoop, source: source, mode: runLoopMode)
      }
    }
  }

  // MARK: Public

  public func createObserver(process: pid_t) throws(AXClientError) {
    var outObserver: AXClient.Observer?
    let result = client.observerCreate(application: process, outObserver: &outObserver)
    guard result == .success else {
      throw AXClientError(axError: result)
    }

    guard let outObserver else {
      throw AXClientError.unknown
    }

    if let existing = observers[process], let runLoop = existing.runLoop, let source = existing.runLoopSource {
      let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
      runLoopClient.removeSource(runLoop: runLoop, source: source, mode: runLoopMode)
    }

    let box = AXObserverCallbackBox<AXClient.ObserverCallback, AXClient.ObserverCallbackWithInfo>()
    observers[process] = ObserverData(token: UUID(), observer: outObserver, box: box)
  }

  @concurrent
  public nonisolated func add(
    notification: AXNotification,
    to process: pid_t,
    element: AXClient.UIElement,
  ) async throws(AXClientError) {
    let target = try await observerTarget(for: process)
    let result = withExtendedLifetime(target.box) {
      let refcon = UnsafeMutableRawPointer(Unmanaged.passUnretained(target.box).toOpaque())
      return client.observerAddNotification(
        observer: target.observer,
        element: element,
        notification: notification.rawValue as CFString,
        refcon: refcon,
      )
    }
    guard result == .success else {
      throw AXClientError(axError: result)
    }
  }

  public func notifications(for process: pid_t) -> AsyncThrowingStream<(pid_t, AXClient.UIElement, AXNotification), any Error> {
    let (stream, continuation) = AsyncThrowingStream.makeStream(
      of: (pid_t, AXClient.UIElement, AXNotification).self,
      throwing: (any Error).self,
    )

    guard var observerData = observers[process] else {
      assertionFailure()
      continuation.finish(throwing: AXClientError.unknown)
      return stream
    }

    observerData.box.callback = { _, uiElement, notification in
      let notificationString = notification as String
      guard let axNotification = AXNotification(rawValue: notificationString) else { return }
      continuation.yield((process, uiElement, axNotification))
    }

    let runLoopSource = client.observerGetRunLoopSource(observer: observerData.observer)
    guard let currentRunLoop = runLoopClient.getCurrent() else {
      continuation.finish(throwing: AXClientError.unknown)
      return stream
    }

    observerData.runLoop = currentRunLoop
    observerData.runLoopSource = runLoopSource
    observers[process] = observerData
    let token = observerData.token

    continuation.onTermination = { [weak self] _ in
      Task {
        await self?.removeObserver(process: process, token: token, runLoop: currentRunLoop, source: runLoopSource)
      }
    }

    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    runLoopClient.addSource(runLoop: currentRunLoop, source: runLoopSource, mode: runLoopMode)

    return stream
  }

  // MARK: Private

  // swiftlint:disable:next no_unchecked_sendable
  private struct ObserverTarget: @unchecked Sendable {
    let observer: AXClient.Observer
    let box: AXObserverCallbackBox<AXClient.ObserverCallback, AXClient.ObserverCallbackWithInfo>
  }

  private struct ObserverData {
    let token: UUID
    let observer: AXClient.Observer
    let box: AXObserverCallbackBox<AXClient.ObserverCallback, AXClient.ObserverCallbackWithInfo>
    var runLoop: RunLoopClient.RunLoop?
    var runLoopSource: RunLoopClient.RunLoopSource?
  }

  private let client: AXClient
  private let runLoopClient: RunLoopClient
  private var observers = [pid_t: ObserverData]()

  private func observerTarget(for process: pid_t) throws(AXClientError) -> ObserverTarget {
    guard let observerData = observers[process] else {
      throw .unknown
    }
    return ObserverTarget(observer: observerData.observer, box: observerData.box)
  }

  private func removeObserver(
    process: pid_t,
    token: UUID,
    runLoop: RunLoopClient.RunLoop,
    source: RunLoopClient.RunLoopSource,
  ) {
    let runLoopMode = CFRunLoopMode.commonModes as CFRunLoopMode
    runLoopClient.removeSource(runLoop: runLoop, source: source, mode: runLoopMode)
    if observers[process]?.token == token {
      observers.removeValue(forKey: process)
    }
  }

}
