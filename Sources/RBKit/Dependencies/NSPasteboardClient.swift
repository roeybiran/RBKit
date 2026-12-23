@preconcurrency import AppKit.NSPasteboard
import Dependencies
import DependenciesMacros

// MARK: - NSPasteboardClient

@DependencyClient
public struct NSPasteboardClient: Sendable {
  public var clearContents: @Sendable () -> Void
  public var pasteboardItems: @Sendable () -> [NSPasteboardItem]?
  public var setString: @Sendable (_ string: String, _ dataType: NSPasteboard.PasteboardType) -> Bool = { _, _ in false }
  public var writeObjects: @Sendable (_ objects: [any NSPasteboardWriting]) -> Bool = { _ in false }
}

// MARK: DependencyKey

extension NSPasteboardClient: DependencyKey {
  public static let liveValue = Self(
    clearContents: { NSPasteboard.general.clearContents() },
    pasteboardItems: { NSPasteboard.general.pasteboardItems },
    setString: { NSPasteboard.general.setString($0, forType: $1) },
    writeObjects: { NSPasteboard.general.writeObjects($0) },
  )

  public static let testValue = Self()
}

extension DependencyValues {
  public var nsPasteboardClient: NSPasteboardClient {
    get { self[NSPasteboardClient.self] }
    set { self[NSPasteboardClient.self] = newValue }
  }
}
