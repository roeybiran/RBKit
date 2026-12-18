import Dependencies

/// https://github.com/lwouis/alt-tab-macos/blob/master/src/api-wrappers/AXUIElement.swift
nonisolated public func withRetryingOnAXTimeout<T>(
  retryingEvery interval: Duration = .seconds(0.25),
  until timeout: Duration = .seconds(120),
  execute closure: @Sendable () async throws -> T,
) async throws -> T {
  @Dependency(\.continuousClock) var continuousClock

  func retry(on clock: some Clock<Duration>) async throws -> T {
    let start = clock.now
    let deadline = start.advanced(by: timeout)
    var elapsed = Duration.zero

    while elapsed < timeout {
      if deadline > start, clock.now >= deadline {
        break
      }
      try Task.checkCancellation()
      do {
        return try await closure()
      } catch AXClientError.cannotComplete {
        try await clock.sleep(for: interval)
        elapsed += interval
      }
    }

    throw AXClientError.cannotComplete
  }

  return try await retry(on: continuousClock)
}
