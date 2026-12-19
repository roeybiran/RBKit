@preconcurrency import AppKit
import Dependencies
import DependenciesMacros
import Foundation

/// https://developer.apple.com/documentation/foundation/nskeyvalueobservedchange/newvalue
/// "newValue and oldValue will only be non-nil if .new/.old is passed to observe(). In general, get the most up to date value by accessing it directly on the observed object instead."
/// https://stackoverflow.com/questions/56427889/kvo-swift-newvalue-is-always-nil
@MainActor
struct AppWatcher: Sendable {

  // MARK: Internal

  func events() -> AsyncStream<AppWatcherEvent> {
    @Dependency(\.nsWorkspaceClient) var nsWorkspaceClient
    let (stream, continuation) = AsyncStream.makeStream(of: AppWatcherEvent.self)

    let task = Task { [self, nsWorkspaceClient] in
      let observedApps = ObservedApps()

      await withTaskGroup(of: Void.self) { workspaceTaskGroup in
        // MARK: - Running Applications
        workspaceTaskGroup.addTask { [self] in
          await observeRunningApplications(
            nsWorkspaceClient: nsWorkspaceClient,
            observedApps: observedApps,
            continuation: continuation,
          )
        }

        // MARK: - Frontmost Application
        workspaceTaskGroup.addTask {
          await Self.observeFrontmostApplication(
            nsWorkspaceClient: nsWorkspaceClient,
            observedApps: observedApps,
            continuation: continuation,
          )
        }

        // MARK: - Menu Bar Owning Application
        workspaceTaskGroup.addTask {
          await Self.observeMenuBarOwningApplication(
            nsWorkspaceClient: nsWorkspaceClient,
            observedApps: observedApps,
            continuation: continuation,
          )
        }
      }

      continuation.finish()
    }

    continuation.onTermination = { _ in
      task.cancel()
    }

    return stream
  }

  // MARK: Private

  @MainActor
  private final class ObservedApps {
    var set = Set<NSRunningApplication>()
  }

  private enum ObservationError: Error {
    case terminated
  }

  private static func observeFrontmostApplication(
    nsWorkspaceClient: NSWorkspaceClient,
    observedApps: ObservedApps,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    for await change in nsWorkspaceClient.frontmostApplication(options: [.initial, .old, .new]) {
      if let deactivatedApp = change.oldValue ?? nil, observedApps.set.contains(deactivatedApp) {
        debugLog(event: .deactivated, app: deactivatedApp)
        continuation.yield(.deactivated(deactivatedApp))
      }

      if let activatedApp = change.newValue ?? nil, observedApps.set.contains(activatedApp) {
        debugLog(event: .activated, app: activatedApp)
        continuation.yield(.activated(activatedApp))
      }
    }
  }

  private static func observeMenuBarOwningApplication(
    nsWorkspaceClient: NSWorkspaceClient,
    observedApps: ObservedApps,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    for await change in nsWorkspaceClient.menuBarOwningApplication(options: [.initial, .old, .new]) {
      if let disownedApp = change.oldValue ?? nil, observedApps.set.contains(disownedApp) {
        debugLog(event: .disownedMenuBar, app: disownedApp)
        continuation.yield(.disownedMenuBar(disownedApp))
      }

      if let owningApp = change.newValue ?? nil, observedApps.set.contains(owningApp) {
        debugLog(event: .ownedMenuBar, app: owningApp)
        continuation.yield(.ownedMenuBar(owningApp))
      }
    }
  }

  private static func observeIsFinishedLaunching(
    _ app: NSRunningApplication,
    client: NSRunningApplicationClient,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    for await isFinishedLaunching in client
      .boolChanges(app, \.isFinishedLaunching, [.initial, .new])
      .compactMap(\.newValue)
      .filter(\.self)
    {
      assert(isFinishedLaunching)
      debugLog(event: .isFinishedLaunching(isFinishedLaunching), app: app)
      continuation.yield(.didFinishedLaunching(app))
    }
  }

  private static func observeActivationPolicy(
    _ app: NSRunningApplication,
    client: NSRunningApplicationClient,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    for await activationPolicy in client
      .activationPolicyChanges(app, \.activationPolicy, [.new])
      .compactMap(\.newValue)
    {
      debugLog(event: .activationPolicy(activationPolicy), app: app)
      continuation.yield(.activationPolicyChanged(app))
    }
  }

  private static func observeIsHidden(
    _ app: NSRunningApplication,
    client: NSRunningApplicationClient,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    for await isHidden in client
      .boolChanges(app, \.isHidden, [.new])
      .compactMap(\.newValue)
    {
      debugLog(event: .isHidden(isHidden), app: app)
      continuation.yield(isHidden ? .hidden(app) : .unhidden(app))
    }
  }

  private static func observeIsTerminated(
    _ app: NSRunningApplication,
    client: NSRunningApplicationClient,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async throws {
    for await isTerminated in client
      .boolChanges(app, \.isTerminated, [.new])
      .compactMap(\.newValue)
      .filter(\.self)
    {
      assert(isTerminated)
      debugLog(event: .terminated(isTerminated), app: app)
      continuation.yield(.terminated(app))
      throw ObservationError.terminated
    }
  }

  private func observeRunningApplications(
    nsWorkspaceClient: NSWorkspaceClient,
    observedApps: ObservedApps,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    await withTaskGroup(of: Void.self) { appTaskGroup in
      for await potentiallyUnsafeApps in nsWorkspaceClient
        .runningApplications(options: [.initial, .new])
        .compactMap(\.newValue)
      {
        let batchOfSafeApps = potentiallyUnsafeApps.filter { isSafe($0) }
        continuation.yield(.launched(batchOfSafeApps))

        for safeApp in batchOfSafeApps {
          debugLog(event: .launched, app: safeApp)
          observedApps.set.insert(safeApp)
          nonisolated(unsafe) let app = safeApp
          appTaskGroup.addTask { [self] in
            await observeSingleApp(app, observedApps: observedApps, continuation: continuation)
          }
        }
      }
    }
  }

  private func observeSingleApp(
    _ app: NSRunningApplication,
    observedApps: ObservedApps,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async {
    do {
      try await observeRunningApplication(app, continuation: continuation)
    } catch ObservationError.terminated {
      observedApps.set.remove(app)
    } catch is CancellationError {
    } catch {
      assertionFailure("Unexpected AppWatcher observation error: \(error)")
    }
  }

  private func observeRunningApplication(
    _ app: NSRunningApplication,
    continuation: AsyncStream<AppWatcherEvent>.Continuation,
  ) async throws {
    @Dependency(\.nsRunningApplicationClient) var nsRunningApplicationClient
    nonisolated(unsafe) let app = app
    try await withThrowingTaskGroup(of: Void.self) { taskGroup in
      taskGroup.addTask { [nsRunningApplicationClient] in
        await Self.observeIsFinishedLaunching(
          app,
          client: nsRunningApplicationClient,
          continuation: continuation,
        )
      }

      taskGroup.addTask { [nsRunningApplicationClient] in
        await Self.observeActivationPolicy(
          app,
          client: nsRunningApplicationClient,
          continuation: continuation,
        )
      }

      taskGroup.addTask { [nsRunningApplicationClient] in
        await Self.observeIsHidden(
          app,
          client: nsRunningApplicationClient,
          continuation: continuation,
        )
      }

      // Throwing here cancels the sibling observers for this app.
      taskGroup.addTask { [nsRunningApplicationClient] in
        try await Self.observeIsTerminated(
          app,
          client: nsRunningApplicationClient,
          continuation: continuation,
        )
      }

      while try await taskGroup.next() != nil { }
    }
  }

  private func isSafe(_ app: NSRunningApplication) -> Bool {
    @Dependency(\.sysctlClient) var sysctlClient
    if app == .current {
      return false
    }

    // https://github.com/lwouis/alt-tab-macos/pull/3554
    let isPasswords = app.bundleIdentifier == "com.apple.Passwords"
    if let nsFileType = getNSFileType(pid: app.processIdentifier), !isPasswords, nsFileType == "'XPC!'" {
      debugLog(event: .skippingXPC(nsFileType), app: app)
      return false
    }

    if sysctlClient.isZombie(pid: app.processIdentifier) {
      debugLog(event: .skippingZombie, app: app)
      return false
    }

    return true
  }

  /// "these private APIs are more reliable than Bundle.init? as it can return nil (e.g. for com.apple.dock.etci)"
  /// https://github.com/lwouis/alt-tab-macos/blob/70ee681757628af72ed10320ab5dcc552dcf0ef6/src/logic/Applications.swift#L115
  private func getNSFileType(pid: pid_t) -> String? {
    @Dependency(\.processesClient) var processesClient
    var psn = ProcessSerialNumber()
    _ = processesClient.getProcessForPID(pid: pid, psn: &psn)
    var info = ProcessInfoRec()
    _ = processesClient.getProcessInformation(psn: &psn, info: &info)
    // https://github.com/lwouis/alt-tab-macos/blob/70ee681757628af72ed10320ab5dcc552dcf0ef6/src/api-wrappers/HelperExtensions.swift#L174
    let nsFileType = NSFileTypeForHFSTypeCode(info.processType)

    assert({
      if let nsFileType, nsFileType.contains("XPC") {
        nsFileType == "'XPC!'"
      } else {
        true
      }
    }())

    return nsFileType
  }
}
