import AppKit
import Dependencies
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
  func `reposition should move panel to topLeftPoint without saving position`() {
    let center = NotificationCenter()
    var savePositionCalled = false
    let expectedTopLeft = CGPoint(x: 300, y: 700)

    let panel = withDependencies { d in
      d.notificationCenter = center
      d.commandPalettePositionManagerClient.topLeftPoint = { _ in expectedTopLeft }
      d.commandPalettePositionManagerClient.savePosition = { _, _ in
        savePositionCalled = true
      }
    } operation: {
      CommandPalettePanel(
        contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
        styleMask: [],
        backing: .buffered,
        defer: false,
      )
    }

    panel.reposition()

    #expect(panel.frame.origin.x == expectedTopLeft.x)
    #expect(panel.frame.maxY == expectedTopLeft.y)
    #expect(!savePositionCalled)
  }

  @Test
  func `resetPosition should clear saved position and reposition panel`() {
    var resetCalled = false
    let centeredTopLeft = CGPoint(x: 200, y: 600)

    let panel = withDependencies { d in
      d.commandPalettePositionManagerClient.resetPosition = {
        resetCalled = true
      }
      d.commandPalettePositionManagerClient.topLeftPoint = { _ in centeredTopLeft }
    } operation: {
      CommandPalettePanel(
        contentRect: NSRect(x: 0, y: 0, width: 480, height: 270),
        styleMask: [],
        backing: .buffered,
        defer: false,
      )
    }

    panel.resetPosition()

    #expect(resetCalled)
    #expect(panel.frame.origin.x == centeredTopLeft.x)
    #expect(panel.frame.maxY == centeredTopLeft.y)
  }
}
