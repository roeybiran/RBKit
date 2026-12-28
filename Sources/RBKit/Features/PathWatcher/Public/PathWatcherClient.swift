import Dependencies
import DependenciesMacros
import Foundation
import System

private let DEFAULT_QUEUE_LABEL = "com.roeybiran.FSEventKit.queue"

// MARK: - PathWatcherClient

@DependencyClient
public struct PathWatcherClient: Sendable {
  @DependencyEndpoint(method: "events")
  public var watchPath: @Sendable (
    _ path: FilePath,
    _ mask: DispatchSource.FileSystemEvent,
    _ queue: DispatchQueue?,
  ) -> AsyncThrowingStream<DispatchSource.FileSystemEvent, any Swift.Error> = { _, _, _ in AsyncThrowingStream { $0.finish() } }

  @DependencyEndpoint(method: "events")
  public var watchPathsRecursively: @Sendable (
    _ paths: [String],
    _ latency: TimeInterval,
    _ queue: DispatchQueue?,
    _ sinceWhen: PathWatcherEvent.ID?,
    _ flags: PathWatcherFlag?,
  ) -> AsyncThrowingStream<[PathWatcherEvent], any Swift.Error> = { _, _, _, _, _ in AsyncThrowingStream { $0.finish() } }
}

extension PathWatcherClient {
  public static var liveValue: Self {
    Self(
      watchPath: { path, mask, queue in
        @Dependency(\.fileDescriptorClient) var fileDescriptorClient
        @Dependency(\.dispatchSourceFileSystemObjectClient) var dispatchSourceFileSystemObjectClient

        let (stream, continuation) = AsyncThrowingStream.makeStream(
          of: DispatchSource.FileSystemEvent.self,
          throwing: (any Swift.Error).self,
        )

        let fileDescriptor: FileDescriptor
        do {
          fileDescriptor = try fileDescriptorClient.open(path: path, mode: .readOnly, options: [.eventOnly])
        } catch {
          continuation.finish(throwing: error)
          return stream
        }

        let source = dispatchSourceFileSystemObjectClient.make(
          fileDescriptor: fileDescriptor.rawValue,
          eventMask: mask,
          queue: queue,
        )
        dispatchSourceFileSystemObjectClient.setEventHandler(object: source, qos: .unspecified, flags: []) {
          continuation.yield(dispatchSourceFileSystemObjectClient.data(object: source))
        }
        dispatchSourceFileSystemObjectClient.resume(object: source)
        continuation.onTermination = { _ in
          dispatchSourceFileSystemObjectClient.cancel(object: source)
          let handle = dispatchSourceFileSystemObjectClient.handle(object: source)
          let fileDescriptor = FileDescriptor(rawValue: handle)
          try? fileDescriptorClient.close(fileDescriptor: fileDescriptor)
        }

        return stream
      },
      watchPathsRecursively: { paths, latency, queue, sinceWhen, flags in
        @Dependency(\.fsEventStreamClient) var fsEventStreamClient

        let defaultQueue = queue ?? DispatchQueue(label: DEFAULT_QUEUE_LABEL, qos: .background)
        let defaultSinceWhen = sinceWhen ?? .now
        let defaultFlags = flags ?? .none

        let (stream, continuation) = AsyncThrowingStream.makeStream(of: [PathWatcherEvent].self, throwing: (any Swift.Error).self)

        let wrapper = Box { result in
          continuation.yield(result)
        }

        var context = FSEventStreamContext(
          version: 0,
          info: Unmanaged.passUnretained(wrapper).toOpaque(),
          retain: Box.retain,
          release: Box.release,
          copyDescription: nil,
        )

        guard
          let ref = withExtendedLifetime(wrapper, {
            fsEventStreamClient.create(
              allocator: nil,
              callback: { _, info, count, paths, flags, ids in
                guard
                  let info,
                  let eventPaths = Unmanaged<CFArray>
                    .fromOpaque(paths)
                    .takeUnretainedValue() as? [String]
                else { return }

                if count != eventPaths.count { return }

                let wrapper = Unmanaged<Box>
                  .fromOpaque(info)
                  .takeUnretainedValue()

                var events = [PathWatcherEvent]()

                for i in 0 ..< count {
                  events.append(
                    PathWatcherEvent(
                      path: eventPaths[i],
                      flag: PathWatcherEvent.Flag(rawValue: flags[i]),
                      id: ids[i],
                    )
                  )
                }

                wrapper.eventHandler(events)
              },
              context: &context,
              pathsToWatch: paths as CFArray,
              sinceWhen: defaultSinceWhen,
              latency: latency as CFTimeInterval,
              flags: defaultFlags.union(.useCFTypes).rawValue,
            )
          })
        else {
          continuation.finish(throwing: PathWatcherError.streamCreationFailed)
          return stream
        }

        fsEventStreamClient.setDispatchQueue(streamRef: ref, queue: defaultQueue)

        guard fsEventStreamClient.start(streamRef: ref) else {
          fsEventStreamClient.setDispatchQueue(streamRef: ref, queue: nil)
          fsEventStreamClient.invalidate(streamRef: ref)
          fsEventStreamClient.release(streamRef: ref)
          continuation.finish(throwing: PathWatcherError.streamStartFailed)
          return stream
        }

        nonisolated(unsafe) let streamRef = ref
        continuation.onTermination = { _ in
          fsEventStreamClient.stop(streamRef: streamRef)
          fsEventStreamClient.setDispatchQueue(streamRef: streamRef, queue: nil)
          fsEventStreamClient.invalidate(streamRef: streamRef)
          fsEventStreamClient.release(streamRef: streamRef)
        }

        return stream
      },
    )
  }

}

extension DependencyValues {
  @DependencyEntry(liveValue: PathWatcherClient.liveValue)
  public var pathWatcherClient = PathWatcherClient()
}

// MARK: - Box

private final class Box {

  // MARK: Lifecycle

  init(eventHandler: @escaping ([PathWatcherEvent]) -> Void) {
    self.eventHandler = eventHandler
  }

  // MARK: Internal

  static let retain: @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer? = { info in
    guard let info else { return nil }
    _ = Unmanaged<Box>.fromOpaque(info).retain()
    return info
  }

  static let release: @convention(c) (UnsafeRawPointer?) -> Void = { info in
    guard let info else { return }
    Unmanaged<Box>.fromOpaque(info).release()
  }

  let eventHandler: (_ events: [PathWatcherEvent]) -> Void

}
