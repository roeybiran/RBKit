@preconcurrency import CoreFoundation
@preconcurrency import Foundation

// MARK: - CFRunLoopClientLive

public enum CFRunLoopClientLive {

  public struct Current: CFRunLoopClientProtocol {
    public init() { }

    public typealias RunLoop = CFRunLoop
    public typealias RunLoopSource = CFRunLoopSource

    public func getCurrent() -> RunLoop? {
      CFRunLoopGetCurrent()
    }

    public func addSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode) {
      CFRunLoopAddSource(runLoop, source, mode)
    }

    public func removeSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode) {
      CFRunLoopRemoveSource(runLoop, source, mode)
    }
  }

  public struct Main: CFRunLoopClientProtocol {

    // MARK: Lifecycle

    public init() { }

    // MARK: Public

    public typealias RunLoop = CFRunLoop
    public typealias RunLoopSource = CFRunLoopSource

    public func getCurrent() -> RunLoop? {
      CFRunLoopGetMain()
    }

    public func addSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode) {
      Self.onMainThread {
        CFRunLoopAddSource(runLoop, source, mode)
      }
    }

    public func removeSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode) {
      Self.onMainThread {
        CFRunLoopRemoveSource(runLoop, source, mode)
      }
    }

    // MARK: Private

    /// The main run loop's sources must only change on the main thread.
    ///
    /// `CFRunLoopAddSource` and `CFRunLoopRemoveSource` take the run loop's lock, but `CFCopyDescription` of a run loop
    /// walks its sources without it. System frameworks describe the main run loop from the main thread (LaunchServices
    /// does so when a `NSRunningApplication` key-value observer is removed and its debug log is being collected), so a
    /// source removed and released from another thread at that moment is read after it was freed.
    ///
    /// Returning only once the change is made lets a caller release whatever owns the source right after removing it.
    private static func onMainThread(_ body: @Sendable () -> Void) {
      if Thread.isMainThread {
        body()
      } else {
        DispatchQueue.main.sync(execute: body)
      }
    }
  }

  /// https://github.com/lwouis/alt-tab-macos/blob/master/src/util/BackgroundWork.swift
  public final class Background: Sendable {

    // MARK: Lifecycle

    public init(name: String, qualityOfService: QualityOfService = .userInitiated) {
      let thread = WorkerThread(name: name, qualityOfService: qualityOfService)
      self.thread = thread
      thread.start()
      thread.ready.wait()
    }

    // MARK: Public

    public var isExecuting: Bool {
      thread.isExecuting
    }

    public var name: String? {
      thread.name
    }

    public var qualityOfService: QualityOfService {
      thread.qualityOfService
    }

    // MARK: Fileprivate

    fileprivate var runLoop: CFRunLoop? {
      thread.runLoop
    }

    // MARK: Private

    private final class WorkerThread: Thread {

      // MARK: Lifecycle

      init(name: String, qualityOfService: QualityOfService) {
        super.init()
        self.name = name
        self.qualityOfService = qualityOfService
      }

      // MARK: Internal

      let ready = DispatchSemaphore(value: 0)
      nonisolated(unsafe) var runLoop: CFRunLoop?

      override func main() {
        runLoop = CFRunLoopGetCurrent()
        addDummySourceToPreventRunLoopTermination()
        ready.signal()
        CFRunLoopRun()
      }

      // MARK: Private

      private func addDummySourceToPreventRunLoopTermination() {
        var context = CFRunLoopSourceContext()
        context.perform = { _ in }

        guard let source = CFRunLoopSourceCreate(nil, 0, &context) else { return }
        CFRunLoopAddSource(runLoop, source, .commonModes)
      }
    }

    private nonisolated(unsafe) let thread: WorkerThread

  }

}

// MARK: - CFRunLoopClientLive.Background + CFRunLoopClientProtocol

extension CFRunLoopClientLive.Background: CFRunLoopClientProtocol {

  public typealias RunLoop = CFRunLoop
  public typealias RunLoopSource = CFRunLoopSource

  public func getCurrent() -> RunLoop? {
    runLoop
  }

  public func addSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode) {
    CFRunLoopAddSource(runLoop, source, mode)
  }

  public func removeSource(runLoop: RunLoop, source: RunLoopSource, mode: CFRunLoopMode) {
    CFRunLoopRemoveSource(runLoop, source, mode)
  }

}
