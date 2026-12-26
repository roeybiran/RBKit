import AppKit
import Dependencies
import Sharing
import Testing
@testable import RBKit

// MARK: - CommandPalettePanelTests

@MainActor
struct CommandPalettePanelTests {

  // MARK: Internal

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

    let expectedX = max(visibleFrame.minX, visibleFrame.midX - (panel.frame.width / 2))
    let expectedTopY = max(
      min(visibleFrame.maxY, visibleFrame.minY + panel.frame.height),
      min(visibleFrame.maxY - (visibleFrame.height * 0.2), visibleFrame.maxY),
    )
    let expectedOrigin = CGPoint(x: expectedX, y: expectedTopY - panel.frame.height)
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

  @Test
  func `first click on a non-key panel starts a drag while the button stays pressed`() throws {
    try withDragPanel(pressedMouseButtons: 1) { panel, mouse in
      try #require(!panel.isKeyWindow)
      panel.steps = [.move(CGPoint(x: 340, y: 230))]

      try panel.sendEvent(panel.mouseEvent(.leftMouseDown))

      #expect(mouse.location == CGPoint(x: 340, y: 230))
      #expect(panel.trackingCount == 1)
      #expect(panel.frame.origin == CGPoint(x: 140, y: 130))
    }
  }

  @Test
  func `first click on a non-key panel does not drag once the button is released`() throws {
    try withDragPanel(pressedMouseButtons: 0) { panel, _ in
      try #require(!panel.isKeyWindow)
      panel.steps = [.move(CGPoint(x: 340, y: 230))]

      try panel.sendEvent(panel.mouseEvent(.leftMouseDown))

      #expect(panel.trackingCount == 0)
      #expect(panel.frame.origin == CGPoint(x: 100, y: 100))
    }
  }

  @Test
  func `drag keeps the top edge under the cursor when the height changes midway`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 320, y: 220)),
        .perform { panel in
          var frame = panel.frame
          frame.origin.y -= 100
          frame.size.height += 100
          panel.setFrame(frame, display: false)
        },
        .move(CGPoint(x: 340, y: 230)),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame == CGRect(x: 140, y: 30, width: 400, height: 300))
    }
  }

  @Test
  func `closing the panel midway ends the drag`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 320, y: 220)),
        .perform { $0.close() },
        .move(CGPoint(x: 340, y: 230)),
        .move(CGPoint(x: 360, y: 240)),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 120, y: 120))
      #expect(panel.steps.count == 1)
    }
  }

  @Test
  func `disabling snapping midway ends the drag`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 320, y: 220)),
        .perform { $0.isWindowSnappingEnabled = false },
        .move(CGPoint(x: 340, y: 230)),
        .move(CGPoint(x: 360, y: 240)),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 120, y: 120))
      #expect(panel.steps.count == 1)
    }
  }

  @Test
  func `fast drag across the screen center does not snap back to it`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 900, y: 200)),
        .move(CGPoint(x: 1050, y: 200)),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 850, y: 100))
      #expect(panel.hapticPatterns.isEmpty)
    }
  }

  @Test
  func `drag snaps horizontally to screen center and performs alignment haptic`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 970, y: 300))
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 760, y: 200))
      #expect(panel.hapticPatterns == [.alignment])
    }
  }

  @Test
  func `drag catches horizontal snap line when dragging briskly across it`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 936, y: 300)),
        .move(CGPoint(x: 986, y: 300)),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 760, y: 200))
      #expect(panel.hapticPatterns == [.alignment])
    }
  }

  @Test
  func `drag snaps top edge to spotlight anchor and snaps both axes at default position`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 952, y: 770))
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 760, y: 664))
      #expect(panel.hapticPatterns == [.alignment])
    }
  }

  @Test
  func `drag resists through breakout well and catches up smoothly`() throws {
    var observedOrigins = [CGPoint]()
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 970, y: 300)),
        .perform { observedOrigins.append($0.frame.origin) },
        .move(CGPoint(x: 1006, y: 300)),
        .perform { observedOrigins.append($0.frame.origin) },
        .move(CGPoint(x: 1012, y: 300)),
        .perform { observedOrigins.append($0.frame.origin) },
        .move(CGPoint(x: 1056, y: 300)),
        .perform { observedOrigins.append($0.frame.origin) },
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(observedOrigins.count == 4)
      #expect(observedOrigins[0].x == 760)
      #expect(observedOrigins[1].x == 760)
      #expect(observedOrigins[2].x > 760)
      #expect(observedOrigins[2].x < 770)
      #expect(observedOrigins[3].x == 856)
      #expect(panel.hapticPatterns == [.alignment])
    }
  }

  @Test
  func `drag with option modifier bypasses active snap`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 960, y: 764)),
        .move(CGPoint(x: 965, y: 759), modifierFlags: .option),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin == CGPoint(x: 765, y: 659))
    }
  }

  @Test
  func `drag clamps top edge to visible frame maxY`() throws {
    try withDragPanel { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 400, y: 1030))
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.maxY == 1080)
    }
  }

  @Test
  func `drag resets horizontal snap state when crossing to a secondary screen with negative coordinates`() throws {
    let primary = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    let secondary = Screen.mock(x: -1920, y: -1080, w: 1920, h: 1080)
    let secondaryCenterOriginX = secondary.visibleFrame.midX - 200
    let secondaryTargetOriginY = secondary.visibleFrame.maxY - (secondary.visibleFrame.height * 0.2) - 200

    try withDragPanel(screens: [primary, secondary]) { panel, _ in
      panel.steps = [
        .move(CGPoint(x: 960, y: 764)),
        .move(CGPoint(x: secondaryCenterOriginX + 24 + 200, y: secondaryTargetOriginY + 100)),
      ]

      try panel.mouseDown(with: panel.mouseEvent(.leftMouseDown))

      #expect(panel.frame.origin.x == secondaryCenterOriginX + 24)
      #expect(panel.frame.origin.y == secondaryTargetOriginY)
    }
  }

  // MARK: Private

  private func withDragPanel(
    pressedMouseButtons: Int = 1,
    screens: [Screen] = [.mock(x: 0, y: 0, w: 1920, h: 1080)],
    operation: (ScriptedDragPanel, MouseMock) throws -> Void,
  ) throws {
    let mouse = MouseMock()
    let hapticRecorder = HapticRecorder()
    try withDependencies { d in
      d.notificationCenter = NotificationCenter()
      d.preferredScreenClient.preferredScreen = { nil }
      d.screenClient.screens = { screens }
      d.nsWorkspaceClient.accessibilityDisplayShouldReduceMotion = { true }
      d.nsEventClient.mouseLocation = { mouse.location }
      d.nsEventClient.pressedMouseButtons = { pressedMouseButtons }
      d.nsHapticFeedbackClient.perform = { pattern, _ in
        hapticRecorder.patterns.append(pattern)
      }
    } operation: {
      let panel = ScriptedDragPanel(
        contentRect: NSRect(x: 100, y: 100, width: 400, height: 200),
        styleMask: [],
        backing: .buffered,
        defer: false,
      )
      panel.mouse = mouse
      panel.hapticRecorder = hapticRecorder
      panel.alphaValue = 0
      panel.orderFrontRegardless()
      defer { panel.close() }
      panel.setFrame(CGRect(x: 100, y: 100, width: 400, height: 200), display: false)
      try operation(panel, mouse)
    }
  }
}

// MARK: - HapticRecorder

@MainActor
private final class HapticRecorder {
  var patterns = [NSHapticFeedbackManager.FeedbackPattern]()
}

// MARK: - MouseMock

@MainActor
private final class MouseMock {
  var location = CGPoint(x: 300, y: 200)
}

// MARK: - ScriptedDragPanel

private final class ScriptedDragPanel: CommandPalettePanel {
  enum Step {
    case move(CGPoint, modifierFlags: NSEvent.ModifierFlags = [])
    case perform((ScriptedDragPanel) -> Void)
  }

  var mouse: MouseMock?
  var hapticRecorder: HapticRecorder?
  var steps = [Step]()
  var trackingCount = 0

  var hapticPatterns: [NSHapticFeedbackManager.FeedbackPattern] {
    hapticRecorder?.patterns ?? []
  }

  override func constrainFrameRect(_ frameRect: NSRect, to _: NSScreen?) -> NSRect {
    frameRect
  }

  override func trackEvents(
    matching _: NSEvent.EventTypeMask,
    timeout _: TimeInterval,
    mode _: RunLoop.Mode,
    handler trackingHandler: (NSEvent?, UnsafeMutablePointer<ObjCBool>) -> Void,
  ) {
    trackingCount += 1
    var stop = ObjCBool(false)
    while !stop.boolValue, !steps.isEmpty {
      switch steps.removeFirst() {
      case .move(let location, let modifierFlags):
        mouse?.location = location
        trackingHandler(try? mouseEvent(.leftMouseDragged, modifierFlags: modifierFlags), &stop)

      case .perform(let action):
        action(self)
      }
    }
    if !stop.boolValue {
      trackingHandler(try? mouseEvent(.leftMouseUp), &stop)
    }
  }

  func mouseEvent(
    _ type: NSEvent.EventType,
    modifierFlags: NSEvent.ModifierFlags = [],
  ) throws -> NSEvent {
    try #require(NSEvent.mouseEvent(
      with: type,
      location: CGPoint(x: 200, y: 100),
      modifierFlags: modifierFlags,
      timestamp: 0,
      windowNumber: windowNumber,
      context: nil,
      eventNumber: 0,
      clickCount: 1,
      pressure: 1,
    ))
  }
}
