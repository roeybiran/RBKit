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
    #expect(panel.isMovableByWindowBackground)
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
      #expect(panel.frame.maxY == 675)
      #expect(xFraction == nil)
      #expect(yFraction == nil)
    }
  }
}
