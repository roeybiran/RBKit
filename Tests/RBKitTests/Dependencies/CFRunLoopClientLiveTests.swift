import CoreFoundation
import Dependencies
import Foundation
import RBKit
import Testing

// MARK: - CFRunLoopClientLiveTests

struct CFRunLoopClientLiveTests {

  @Test(.timeLimit(.minutes(1)))
  func `Main, from a background thread, should add and remove sources on the main thread`() async throws {
    let recorder = ThreadRecorder()
    var context = CFRunLoopSourceContext()
    context.info = Unmanaged.passUnretained(recorder).toOpaque()
    // A run loop calls these on the thread that adds or removes the source.
    context.schedule = { info, _, _ in
      guard let info else { return }
      Unmanaged<ThreadRecorder>.fromOpaque(info).takeUnretainedValue().scheduledOnMainThread
        .withValue { $0.append(Thread.isMainThread) }
    }
    context.cancel = { info, _, _ in
      guard let info else { return }
      Unmanaged<ThreadRecorder>.fromOpaque(info).takeUnretainedValue().cancelledOnMainThread
        .withValue { $0.append(Thread.isMainThread) }
    }
    context.perform = { _ in }
    let createdSource = CFRunLoopSourceCreate(nil, 0, &context)
    nonisolated(unsafe) let source = try #require(createdSource)
    let sut = CFRunLoopClientLive.Main()
    let runLoop = try #require(sut.getCurrent())

    await Task.detached {
      #expect(!isCurrentThreadMain())
      sut.addSource(runLoop: runLoop, source: source, mode: .defaultMode)
      #expect(CFRunLoopContainsSource(runLoop, source, .defaultMode))
      sut.removeSource(runLoop: runLoop, source: source, mode: .defaultMode)
      #expect(!CFRunLoopContainsSource(runLoop, source, .defaultMode))
    }.value

    #expect(recorder.scheduledOnMainThread.value == [true])
    #expect(recorder.cancelledOnMainThread.value == [true])
  }
}

private func isCurrentThreadMain() -> Bool {
  Thread.isMainThread
}

// MARK: - ThreadRecorder

private final class ThreadRecorder: Sendable {
  let scheduledOnMainThread = LockIsolated([Bool]())
  let cancelledOnMainThread = LockIsolated([Bool]())
}
