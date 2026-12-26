import AppKit.NSCursor
import Dependencies
import DependenciesMacros

// MARK: - NSCursorClient

@DependencyClient
public struct NSCursorClient: Sendable {
  public var hide: @Sendable @MainActor () -> Void
  public var unhide: @Sendable @MainActor () -> Void
}

extension NSCursorClient {
  public static let liveValue = Self(
    hide: { NSCursor.hide() },
    unhide: { NSCursor.unhide() },
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: NSCursorClient.liveValue)
  public var nsCursorClient = NSCursorClient()
}
