import Carbon
import Dependencies
import DependenciesMacros

// MARK: - SecureEventInputClient

@DependencyClient
public struct SecureEventInputClient: Sendable {
  public var isEnabled: @Sendable () -> Bool = { false }
}

extension SecureEventInputClient {
  public static let liveValue = Self(
    isEnabled: IsSecureEventInputEnabled
  )

  public func events(interval: TimeInterval) -> AsyncStream<Bool> {
    let isEnabled = isEnabled
    @Dependency(\.continuousClock) var clock
    let continuousClock = clock
    return AsyncStream { continuation in
      let task = Task {
        while !Task.isCancelled {
          do {
            try await continuousClock.sleep(for: .seconds(interval))
          } catch {
            break
          }
          continuation.yield(isEnabled())
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in
        task.cancel()
      }
    }
  }
}

extension DependencyValues {
  @DependencyEntry(liveValue: SecureEventInputClient.liveValue)
  public var secureEventInputClient = SecureEventInputClient()
}
