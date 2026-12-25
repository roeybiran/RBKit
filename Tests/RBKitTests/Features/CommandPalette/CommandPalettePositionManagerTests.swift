import Cocoa
import Dependencies
import DependenciesTestSupport
import Sharing
import Testing

@testable import RBKit

// MARK: - CommandPalettePositionManagerTests

@MainActor
struct CommandPalettePositionManagerTests {

  @Test
  func `topLeftPoint with preferred screen at top left with saved coordinates should move to screen`() {
    seedCommandPaletteState(xFraction: 0.5, yFraction: 0.5)

    let topLeftPoint = withDependencies { d in
      let preferredScreen = Screen.mock(x: -1728, y: 1440, w: 1728, h: 1079)
      d.preferredScreenClient.preferredScreen = { preferredScreen }
    } operation: {
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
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
      CommandPalettePositionManager().topLeftPoint(for: TEST_FRAME)
    }

    #expect(topLeftPoint == CGPoint(x: 600, y: 270))
  }

  @Test
  func `topLeftPoint with preferred screen not found should return nil`() {
    seedCommandPaletteState()

    let topLeftPoint = withDependencies { d in
      d.preferredScreenClient.preferredScreen = { nil }
    } operation: {
      CommandPalettePositionManager().topLeftPoint(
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

    CommandPalettePositionManager().savePosition(frame: window, screen: screen)

    #expect(windowOriginXFraction == 0.5)
    #expect(windowOriginYFraction == 0.25)
  }

  @Test
  func `savePosition at a screen to the right should register new coordinates`() {
    @Shared(.commandPaletteOriginXFraction) var windowOriginXFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var windowOriginYFraction: Double? = nil
    let screen = Screen.mock(x: 3840, y: 1080, w: 1920, h: 1080)
    let window = CGRect(x: 4560, y: 1620, width: 480, height: 270)

    CommandPalettePositionManager().savePosition(frame: window, screen: screen)

    #expect(windowOriginXFraction == 0.5)
    #expect(windowOriginYFraction == 0.25)
  }

  @Test
  func `savePosition dragged outside visibleFrame should clamp fractions to 0 through 1`() {
    @Shared(.commandPaletteOriginXFraction) var windowOriginXFraction: Double? = nil
    @Shared(.commandPaletteOriginYFraction) var windowOriginYFraction: Double? = nil
    let screen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)
    let windowAboveTopAndLeft = CGRect(x: -400, y: 900, width: 480, height: 270)

    CommandPalettePositionManager().savePosition(frame: windowAboveTopAndLeft, screen: screen)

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
