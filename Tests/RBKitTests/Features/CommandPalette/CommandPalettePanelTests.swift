import AppKit
import Dependencies
import Sharing
import Testing

@testable import RBKit

@MainActor
struct CommandPalettePanelTests {

  @Test
  func `init should configure window appearance properties`() {
    let panel = CommandPalettePanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
      styleMask: [],
      backing: .buffered,
      defer: false,
    )

    #expect(panel.styleMask.contains(.titled))
    #expect(panel.styleMask.contains(.closable))
    #expect(panel.styleMask.contains(.resizable))
    #expect(panel.styleMask.contains(.fullSizeContentView))
    #expect(panel.styleMask.contains(.nonactivatingPanel))

    #expect(!panel.hidesOnDeactivate)
    #expect(panel.collectionBehavior == .canJoinAllSpaces)
    #expect(panel.level == .floating)

    #expect(panel.standardWindowButton(.miniaturizeButton)?.isHidden == true)
    #expect(panel.standardWindowButton(.zoomButton)?.isHidden == true)
    #expect(panel.standardWindowButton(.closeButton)?.isHidden == true)
    #expect(panel.titlebarAppearsTransparent)
    #expect(panel.titleVisibility == .hidden)

    #expect(panel.animationBehavior == .utilityWindow)
    #expect(panel.isWindowSnappingEnabled)
    #expect(!panel.isMovable)
    #expect(!panel.isMovableByWindowBackground)
    #expect(!panel.isReleasedWhenClosed)
    #expect(panel.isFloatingPanel)
  }

  @Test
  func `canBecomeKey should return true`() {
    let panel = CommandPalettePanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
      styleMask: [],
      backing: .buffered,
      defer: false,
    )

    #expect(panel.canBecomeKey)
  }

  @Test
  func `canBecomeMain should return true`() {
    let panel = CommandPalettePanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
      styleMask: [],
      backing: .buffered,
      defer: false,
    )

    #expect(panel.canBecomeMain)
  }

  @Test
  func `init should preserve provided contentRect`() {
    let contentRect = NSRect(x: 100, y: 200, width: 800, height: 600)
    let panel = CommandPalettePanel(
      contentRect: contentRect,
      styleMask: [],
      backing: .buffered,
      defer: false,
    )

    #expect(panel.frame.size.width == contentRect.width)
    #expect(panel.frame.size.height == contentRect.height)
  }

  @Test
  func `init should combine provided styleMask with required styles`() {
    let customStyle: NSWindow.StyleMask = [.borderless]
    let panel = CommandPalettePanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
      styleMask: customStyle,
      backing: .buffered,
      defer: false,
    )

    #expect(panel.styleMask.contains(.borderless))
    #expect(panel.styleMask.contains(.titled))
    #expect(panel.styleMask.contains(.closable))
    #expect(panel.styleMask.contains(.resizable))
    #expect(panel.styleMask.contains(.fullSizeContentView))
    #expect(panel.styleMask.contains(.nonactivatingPanel))
  }

  @Test
  func `reposition should move panel to preferred screen without overwriting saved position`() {
    let center = NotificationCenter()
    let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    @Shared(.commandPalettePreferredScreen) var preferredScreen = .withKeyboardFocus
    @Shared(.commandPaletteOriginXFraction) var xFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var yFraction: Double? = nil

    $preferredScreen.withLock { $0 = .withKeyboardFocus }
    $xFraction.withLock { $0 = nil }
    $yFraction.withLock { $0 = nil }

    withDependencies { d in
      d.notificationCenter = center
      d.preferredScreenClient.preferredScreen = { screen }
    } operation: {
      let panel = CommandPalettePanel(
        contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
        styleMask: [],
        backing: .buffered,
        defer: false,
      )

      panel.reposition()

      #expect(panel.frame.origin.x == 720)
      #expect(panel.frame.maxY == 864)
      #expect(xFraction == nil)
      #expect(yFraction == nil)
    }
  }

  @Test
  func `resetWindowPosition while hidden forgets the saved position`() {
    let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    @Shared(.commandPaletteOriginXFraction) var xFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var yFraction: Double? = nil
    $xFraction.withLock { $0 = 0.9 }
    $yFraction.withLock { $0 = 0.6 }

    withDependencies { d in
      d.notificationCenter = NotificationCenter()
      d.preferredScreenClient.preferredScreen = { screen }
    } operation: {
      let panel = CommandPalettePanel(
        contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
        styleMask: [],
        backing: .buffered,
        defer: false,
      )

      panel.resetWindowPosition(nil)
      panel.reposition()

      #expect(panel.frame.origin.x == 720)
      #expect(panel.frame.maxY == 864)
    }
  }

  @Test
  func `isWindowSnappingEnabled controls system background dragging`() {
    let snappingPanel = CommandPalettePanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
      styleMask: [],
      backing: .buffered,
      defer: false,
    )
    defer { snappingPanel.close() }
    #expect(snappingPanel.isWindowSnappingEnabled)
    #expect(!snappingPanel.isMovable)
    #expect(!snappingPanel.isMovableByWindowBackground)

    let standardPanel = CommandPalettePanel(
      contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
      styleMask: [],
      backing: .buffered,
      defer: false,
      isWindowSnappingEnabled: false,
    )
    defer { standardPanel.close() }
    #expect(!standardPanel.isWindowSnappingEnabled)
    #expect(standardPanel.isMovable)
    #expect(standardPanel.isMovableByWindowBackground)
  }

  @Test
  func `resetWindowPosition aligns with snapping default anchor`() throws {
    let panel = CommandPalettePanel(
      contentRect: NSRect(x: 40, y: 120, width: 640, height: 300),
      styleMask: [],
      backing: .buffered,
      defer: false,
    )
    defer { panel.close() }

    let visibleFrame = try #require(panel.screen?.visibleFrame)
    panel.resetWindowPosition(nil)

    let expectedOrigin = WindowSnapEngine().defaultOrigin(for: panel.frame.size, in: visibleFrame)
    #expect(abs(panel.frame.origin.x - expectedOrigin.x) <= 1)
    #expect(abs(panel.frame.origin.y - expectedOrigin.y) <= 1)
  }

  @Test(arguments: [true, false])
  func `resetWindowPosition while visible leaves the saved position cleared`(isWindowSnappingEnabled: Bool) {
    @Shared(.commandPaletteOriginXFraction) var xFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var yFraction: Double? = nil

    withDependencies { d in
      d.notificationCenter = .default
      d.preferredScreenClient.preferredScreen = { nil }
    } operation: {
      let panel = CommandPalettePanel(
        contentRect: NSRect(x: 40, y: 120, width: 480, height: 270),
        styleMask: [],
        backing: .buffered,
        defer: false,
        isWindowSnappingEnabled: isWindowSnappingEnabled,
      )
      panel.alphaValue = 0
      panel.orderFrontRegardless()
      defer { panel.close() }
      $xFraction.withLock { $0 = 0.9 }
      $yFraction.withLock { $0 = 0.6 }

      panel.resetWindowPosition(nil)

      #expect(xFraction == nil)
      #expect(yFraction == nil)
    }
  }

  @Test
  func `resetWindowPosition keeps a tall panel inside the visible frame`() throws {
    let panel = CommandPalettePanel(
      contentRect: NSRect(x: 40, y: 120, width: 480, height: 270),
      styleMask: [],
      backing: .buffered,
      defer: false,
    )
    defer { panel.close() }
    let visibleFrame = try #require(panel.screen?.visibleFrame)
    panel.setContentSize(NSSize(width: 480, height: floor(visibleFrame.height * 0.9)))

    panel.resetWindowPosition(nil)

    #expect(panel.frame.minY >= visibleFrame.minY)
    #expect(panel.frame.maxY <= visibleFrame.maxY)
  }

  @Test
  func `display changes move a stranded visible panel onto a remaining screen`() {
    let center = NotificationCenter()
    let remaining = Screen.mock(x: 0, y: 0, w: 1000, h: 700)

    withDependencies { d in
      d.notificationCenter = center
      d.preferredScreenClient.preferredScreen = { nil }
      d.screenClient.screens = { [remaining] }
    } operation: {
      let panel = CommandPalettePanel(
        contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
        styleMask: [],
        backing: .buffered,
        defer: false,
      )
      panel.alphaValue = 0
      panel.orderFrontRegardless()
      defer { panel.close() }
      panel.setFrameOrigin(NSPoint(x: 1200, y: 100))

      center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)

      #expect(remaining.visibleFrame.contains(panel.frame))
    }
  }
}
