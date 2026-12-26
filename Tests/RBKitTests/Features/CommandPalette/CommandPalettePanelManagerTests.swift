import Cocoa
import Dependencies
import DependenciesTestSupport
import Sharing
import Testing

@testable import RBKit

// MARK: - CommandPalettePanelManagerTests

@MainActor
struct CommandPalettePanelManagerTests {

  @Test
  func `topLeftPoint with preferred screen at top left with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: -1728, y: 1440, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: -1104, y: 1979.5))
  }

  @Test
  func `topLeftPoint with preferred screen at top right with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: 2560, y: 1440, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 3184, y: 1979.5))
  }

  @Test
  func `topLeftPoint with preferred screen at bottom left with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: -1728, y: -1117, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: -1104, y: -577.5))
  }

  @Test
  func `topLeftPoint with preferred screen at bottom right with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: 2560, y: -1117, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 3184, y: -577.5))
  }

  @Test
  func `topLeftPoint with preferred screen at top with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: 0, y: 1440, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 624, y: 1979.5))
  }

  @Test
  func `topLeftPoint with preferred screen at bottom with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: 832, y: -1117, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 1456, y: -577.5))
  }

  @Test
  func `topLeftPoint with preferred screen at left with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: -1728, y: 323, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: -1104, y: 862.5))
  }

  @Test
  func `topLeftPoint with preferred screen at right with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: 2560, y: 323, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 3184, y: 862.5))
  }

  @Test
  func `topLeftPoint without saved coordinates should position at horizontal center and upper fifth`() {
    seedCommandPaletteState(xFraction: nil, yFraction: nil)

    let topLeftPoint = withDependencies { d in
      let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
      d.preferredScreenClient.preferredScreen = { screen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 720, y: 864))
  }

  @Test
  func `topLeftPoint with zero yFraction should restore flush to top of visibleFrame`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.0)

    let topLeftPoint = withDependencies { d in
      let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
      d.preferredScreenClient.preferredScreen = { screen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 720, y: 1080))
  }

  @Test
  func `topLeftPoint should clamp within target screen visibleFrame on smaller screen`() {
    seedCommandPaletteState(xFraction: 0.95, yFraction: 0.95)

    let topLeftPoint = withDependencies { d in
      let portraitScreen = Screen.mock(x: 0, y: 0, w: 1080, h: 1920)
      d.preferredScreenClient.preferredScreen = { portraitScreen }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 600, y: 270))
  }

  @Test
  func `topLeftPoint with preferred screen not found should return nil`() {
    seedCommandPaletteState()

    let topLeftPoint = withDependencies { d in
      d.preferredScreenClient.preferredScreen = { nil }
    } operation: {
      CommandPalettePanelManager().topLeftPoint(
        for: CGRect(origin: .zero, size: CGSize(width: 480, height: 270))
      )
    }

    #expect(topLeftPoint == nil)
  }

  @Test
  func `savePosition at a screen to left should register new coordinates`() {
    @Shared(.commandPaletteOriginXFraction) var windowOriginXFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var windowOriginYFraction: Double? = nil
    let screen = Screen.mock(x: -1920, y: -1080, w: 1920, h: 1080)
    let window = CGRect(x: -1200, y: -540, width: 480, height: 270)

    CommandPalettePanelManager().savePosition(frame: window, screen: screen)

    #expect(windowOriginXFraction == 0.5)
    #expect(windowOriginYFraction == 0.25)
  }

  @Test
  func `savePosition at a screen to the right should register new coordinates`() {
    @Shared(.commandPaletteOriginXFraction) var windowOriginXFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var windowOriginYFraction: Double? = nil
    let screen = Screen.mock(x: 3840, y: 1080, w: 1920, h: 1080)
    let window = CGRect(x: 4560, y: 1620, width: 480, height: 270)

    CommandPalettePanelManager().savePosition(frame: window, screen: screen)

    #expect(windowOriginXFraction == 0.5)
    #expect(windowOriginYFraction == 0.25)
  }

  @Test
  func `savePosition dragged outside visibleFrame should clamp fractions to 0 through 1`() {
    @Shared(.commandPaletteOriginXFraction) var windowOriginXFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var windowOriginYFraction: Double? = nil
    let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    let windowAboveTopAndLeft = CGRect(x: -400, y: 900, width: 480, height: 270)

    CommandPalettePanelManager().savePosition(frame: windowAboveTopAndLeft, screen: screen)

    #expect(windowOriginXFraction == 0)
    #expect(windowOriginYFraction == 0)
  }

  @Test
  func `getPreferredScreen withMouseCursor should work immediately on init`() {
    seedCommandPaletteState(preferredScreen: .withMouseCursor)

    let leftScreen = Screen.mock(x: -1920, y: 0, w: 1920, h: 1080)
    let rightScreen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)

    let preferred = withDependencies { d in
      d.notificationCenter = NotificationCenter()
      d.screenClient.screens = { [leftScreen, rightScreen] }
      d.nsEventClient.mouseLocation = { CGPoint(x: -500, y: 500) }
    } operation: {
      let manager = PreferredScreenManager()
      manager.start()
      return manager.getPreferredScreen()
    }

    #expect(preferred == leftScreen)
  }

  @Test
  func `getPreferredScreen withMouseCursor should match cursor in menu bar outside visibleFrame`() {
    seedCommandPaletteState(preferredScreen: .withMouseCursor)

    let screen = Screen.mock(
      frame: CGRect(x: 0, y: 0, width: 1920, height: 1080),
      visibleFrame: CGRect(x: 0, y: 0, width: 1920, height: 1055),
    )

    let preferred = withDependencies { d in
      d.notificationCenter = NotificationCenter()
      d.screenClient.screens = { [screen] }
      d.nsEventClient.mouseLocation = { CGPoint(x: 960, y: 1070) }
    } operation: {
      let manager = PreferredScreenManager()
      manager.start()
      return manager.getPreferredScreen()
    }

    #expect(preferred == screen)
  }

  @Test
  func `getPreferredScreen should initialize and refresh cached screens after screen params change`() async {
    seedCommandPaletteState(preferredScreen: .withMenuBar)

    let center = NotificationCenter()
    let initialScreen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    let updatedScreen = Screen.mock(x: 1920, y: 0, w: 1920, h: 1080)
    nonisolated(unsafe) var screens = [initialScreen]

    let manager = withDependencies { d in
      d.notificationCenter = center
      d.screenClient.main = { screens.first }
      d.screenClient.screens = { screens }
    } operation: {
      PreferredScreenManager()
    }

    manager.start()
    #expect(manager.getPreferredScreen() == initialScreen)

    try? await Task.sleep(for: .milliseconds(10))
    screens = [updatedScreen]
    center.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
    for _ in 1 ... 10 {
      if manager.getPreferredScreen() == updatedScreen { break }
      try? await Task.sleep(for: .milliseconds(10))
    }

    #expect(manager.getPreferredScreen() == updatedScreen)
  }

  @Test
  func `start called twice should be idempotent`() {
    let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    nonisolated(unsafe) var screensCallCount = 0

    let manager = withDependencies { d in
      d.notificationCenter = NotificationCenter()
      d.screenClient.screens = {
        screensCallCount += 1
        return [screen]
      }
    } operation: {
      PreferredScreenManager()
    }

    manager.start()
    manager.start()

    #expect(screensCallCount == 1)
  }

  @Test
  func `getPreferredScreen before start should report issue and fallback to screenClient`() {
    seedCommandPaletteState(preferredScreen: .withMenuBar)
    let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    var preferred: Screen?

    withDependencies { d in
      d.screenClient.screens = { [screen] }
    } operation: {
      withKnownIssue {
        preferred = PreferredScreenManager().getPreferredScreen()
      }
    }

    #expect(preferred == screen)
  }

  @Test
  func `updateDrag snaps horizontally to screen center and shows leading edge guide only`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)
    let targetOriginX = visibleFrame.midX - (windowSize.width / 2)

    let result = try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)
      let update = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX + 10, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      return try #require(update)
    }

    #expect(result.origin.x == targetOriginX)
    #expect(result.origin.y == 200)
    #expect(result.state.isSnappedX)
    #expect(!result.state.isSnappedY)
    #expect(result.state.guideLeadingX == targetOriginX)
    #expect(result.state.guideTopY == nil)
    #expect(result.didSnapX)
    #expect(!result.didSnapY)
  }

  @Test
  func `updateDrag catches snap line when dragging briskly across it`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)
    let targetOriginX = visibleFrame.midX - (windowSize.width / 2)

    try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)

      let beforeUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX - 24, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let beforeCrossing = try #require(beforeUpdate)
      #expect(!beforeCrossing.state.isSnappedX)

      let afterUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX + 26, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let afterCrossing = try #require(afterUpdate)
      #expect(afterCrossing.state.isSnappedX)
      #expect(afterCrossing.didSnapX)
      #expect(afterCrossing.origin.x == targetOriginX)
    }
  }

  @Test
  func `updateDrag hides guides when not snapped`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)
    let rawOrigin = CGPoint(x: 40, y: 120)

    let result = try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)
      let update = manager.updateDrag(
        mouseLocation: rawOrigin,
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      return try #require(update)
    }

    #expect(result.origin == rawOrigin)
    #expect(!result.state.isSnappedX)
    #expect(!result.state.isSnappedY)
    #expect(result.state.guideLeadingX == nil)
    #expect(result.state.guideTopY == nil)
  }

  @Test
  func `updateDrag snaps top edge to spotlight anchor regardless of window height`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let targetTopY = visibleFrame.maxY - (visibleFrame.height * 0.2)

    try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      let compactSize = CGSize(width: 640, height: 80)
      var compactManager = CommandPalettePanelManager()
      compactManager.beginDrag(frame: CGRect(origin: .zero, size: compactSize), mouseLocation: .zero)
      let compactUpdate = compactManager.updateDrag(
        mouseLocation: CGPoint(x: 100, y: (targetTopY + 9) - compactSize.height),
        windowSize: compactSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let compactResult = try #require(compactUpdate)
      #expect(compactResult.origin.y + compactSize.height == targetTopY)
      #expect(compactResult.state.isSnappedY)
      #expect(compactResult.state.guideLeadingX == nil)
      #expect(compactResult.state.guideTopY == targetTopY)
      #expect(compactResult.didSnapY)

      let expandedSize = CGSize(width: 640, height: 420)
      var expandedManager = CommandPalettePanelManager()
      expandedManager.beginDrag(frame: CGRect(origin: .zero, size: expandedSize), mouseLocation: .zero)
      let expandedUpdate = expandedManager.updateDrag(
        mouseLocation: CGPoint(x: 100, y: (targetTopY - 11) - expandedSize.height),
        windowSize: expandedSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let expandedResult = try #require(expandedUpdate)
      #expect(expandedResult.origin.y + expandedSize.height == targetTopY)
      #expect(expandedResult.state.isSnappedY)
      #expect(expandedResult.state.guideTopY == targetTopY)
      #expect(expandedResult.didSnapY)
    }
  }

  @Test
  func `updateDrag snaps both axes at default position with top-leading corner intersection guides`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)
    let defaultOrigin = CGPoint(
      x: visibleFrame.midX - (windowSize.width / 2),
      y: visibleFrame.maxY - (visibleFrame.height * 0.2) - windowSize.height,
    )

    let result = try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)
      let update = manager.updateDrag(
        mouseLocation: CGPoint(x: defaultOrigin.x - 8, y: defaultOrigin.y + 6),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      return try #require(update)
    }

    #expect(result.origin == defaultOrigin)
    #expect(result.state.isSnappedX)
    #expect(result.state.isSnappedY)
    #expect(result.state.guideLeadingX == defaultOrigin.x)
    #expect(result.state.guideTopY == defaultOrigin.y + windowSize.height)
    #expect(result.didSnapX)
    #expect(result.didSnapY)
  }

  @Test
  func `updateDrag resists through breakout well and smoothly catches up without jumping`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)
    let targetOriginX = visibleFrame.midX - (windowSize.width / 2)

    try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)

      let engagedUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX + 10, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let engaged = try #require(engagedUpdate)
      #expect(engaged.state.isSnappedX)
      #expect(engaged.didSnapX)

      let resistedUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX + 46, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let resisted = try #require(resistedUpdate)
      #expect(resisted.origin.x == targetOriginX)
      #expect(resisted.state.isSnappedX)
      #expect(!resisted.didSnapX)

      let justReleasedUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX + 52, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let justReleased = try #require(justReleasedUpdate)
      #expect(!justReleased.state.isSnappedX)
      #expect(justReleased.state.isReleasingX)
      #expect(justReleased.state.guideLeadingX == nil)
      #expect(justReleased.origin.x > targetOriginX)
      #expect(justReleased.origin.x < targetOriginX + 10)

      let caughtUpUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: targetOriginX + 96, y: 200),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let caughtUp = try #require(caughtUpUpdate)
      #expect(!caughtUp.state.isSnappedX)
      #expect(!caughtUp.state.isReleasingX)
      #expect(caughtUp.origin.x == targetOriginX + 96)
    }
  }

  @Test
  func `updateDrag modifier bypass releases active snaps and hides guides`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)
    let defaultOrigin = CGPoint(
      x: visibleFrame.midX - (windowSize.width / 2),
      y: visibleFrame.maxY - (visibleFrame.height * 0.2) - windowSize.height,
    )

    try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)

      let snappedUpdate = manager.updateDrag(
        mouseLocation: defaultOrigin,
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      let snapped = try #require(snappedUpdate)
      #expect(snapped.state.isSnappedX)
      #expect(snapped.state.isSnappedY)

      let rawPoint = CGPoint(x: defaultOrigin.x + 5, y: defaultOrigin.y - 5)
      let bypassedUpdate = manager.updateDrag(
        mouseLocation: rawPoint,
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: true,
      )
      let bypassed = try #require(bypassedUpdate)

      #expect(bypassed.origin == rawPoint)
      #expect(!bypassed.state.isSnappedX)
      #expect(!bypassed.state.isSnappedY)
      #expect(bypassed.state.guideLeadingX == nil)
      #expect(bypassed.state.guideTopY == nil)
      #expect(!bypassed.didSnapX)
      #expect(!bypassed.didSnapY)
    }
  }

  @Test
  func `updateDrag clamps top edge to visible frame maxY`() throws {
    let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let windowSize = CGSize(width: 640, height: 300)

    let result = try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)
      let update = manager.updateDrag(
        mouseLocation: CGPoint(x: 100, y: visibleFrame.maxY - windowSize.height + 50),
        windowSize: windowSize,
        fallbackVisibleFrame: visibleFrame,
        isBypassed: false,
      )
      return try #require(update)
    }

    #expect(result.origin.y + windowSize.height == visibleFrame.maxY)
  }

  @Test
  func `updateDrag handles multi-monitor negative coordinates and resets snap state across screens`() throws {
    let primaryFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
    let secondaryFrame = CGRect(x: -1920, y: -1080, width: 1920, height: 1055)
    let windowSize = CGSize(width: 640, height: 300)
    let primaryDefaultOrigin = CGPoint(
      x: primaryFrame.midX - (windowSize.width / 2),
      y: primaryFrame.maxY - (primaryFrame.height * 0.2) - windowSize.height,
    )
    let secondaryDefaultOrigin = CGPoint(
      x: secondaryFrame.midX - (windowSize.width / 2),
      y: secondaryFrame.maxY - (secondaryFrame.height * 0.2) - windowSize.height,
    )

    try withDependencies { d in
      d.screenClient.screens = { [] }
    } operation: {
      var manager = CommandPalettePanelManager()
      manager.beginDrag(frame: CGRect(origin: .zero, size: windowSize), mouseLocation: .zero)

      let snappedUpdate = manager.updateDrag(
        mouseLocation: primaryDefaultOrigin,
        windowSize: windowSize,
        fallbackVisibleFrame: primaryFrame,
        isBypassed: false,
      )
      let snappedOnPrimary = try #require(snappedUpdate)
      #expect(snappedOnPrimary.state.isSnappedX)

      let switchedUpdate = manager.updateDrag(
        mouseLocation: CGPoint(x: secondaryDefaultOrigin.x + 24, y: secondaryDefaultOrigin.y),
        windowSize: windowSize,
        fallbackVisibleFrame: secondaryFrame,
        isBypassed: false,
      )
      let switchedScreen = try #require(switchedUpdate)
      #expect(!switchedScreen.state.isSnappedX)
      #expect(switchedScreen.state.isSnappedY)
      #expect(switchedScreen.didSnapY)
      #expect(switchedScreen.origin.y == secondaryDefaultOrigin.y)
    }
  }
}

private func seedCommandPaletteState(
  preferredScreen: PreferredScreen = .withKeyboardFocus,
  xFraction: Double? = nil,
  yFraction: Double? = nil,
) {
  @Shared(.commandPalettePreferredScreen) var storedPreferredScreen = .withKeyboardFocus
  @Shared(.commandPaletteOriginXFraction) var storedWindowOriginXFraction: Double? = nil
  @Shared(.commandPaletteOriginYFraction) var storedWindowOriginYFraction: Double? = nil

  $storedPreferredScreen.withLock {
    $0 = preferredScreen
  }
  $storedWindowOriginXFraction.withLock {
    $0 = xFraction
  }
  $storedWindowOriginYFraction.withLock {
    $0 = yFraction
  }
}

extension Screen {
  static func mock(x: Double = 0, y: Double = 0, w: Double = 0, h: Double = 0) -> Self {
    let rect = CGRect(x: x, y: y, width: w, height: h)
    return Screen.mock(frame: rect, visibleFrame: rect)
  }
}

private let TEST_FRAME = CGRect(
  origin: NSPoint(x: 1920 / 4, y: 1080 / 4),
  size: CGSize(width: 480, height: 270),
)
