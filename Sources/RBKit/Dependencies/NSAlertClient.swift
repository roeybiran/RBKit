@preconcurrency import AppKit
import Dependencies
import DependenciesMacros

// MARK: - NSAlertClient

@DependencyClient
public struct NSAlertClient: Sendable {
  public var runModal: @Sendable @MainActor (_ alert: NSAlert) -> NSApplication.ModalResponse = { _ in .OK }
}

extension NSAlertClient {
  public static let liveValue = Self(
    runModal: { $0.runModal() }
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: NSAlertClient.liveValue)
  public var nsAlertClient = NSAlertClient()
}
