import CoreGraphics
import Testing

@testable import RBKit

@Suite
struct WindowSnapEngineTests {

  // MARK: Internal

  @Test
  func `snaps horizontally to screen center and shows leading edge guide only`() {
    let engine = WindowSnapEngine()
    let targetOriginX = visibleFrame.midX - (windowSize.width / 2)
    let rawFrame = CGRect(x: targetOriginX + 10, y: 200, width: windowSize.width, height: windowSize.height)

    let result = engine.evaluate(
      rawFrame: rawFrame,
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )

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
  func `catches snap line when dragging briskly across it`() {
    let engine = WindowSnapEngine()
    let targetOriginX = visibleFrame.midX - (windowSize.width / 2)

    let beforeCrossing = engine.evaluate(
      rawFrame: CGRect(x: targetOriginX - 24, y: 200, width: windowSize.width, height: windowSize.height),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )
    #expect(!beforeCrossing.state.isSnappedX)

    let afterCrossing = engine.evaluate(
      rawFrame: CGRect(x: targetOriginX + 26, y: 200, width: windowSize.width, height: windowSize.height),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: beforeCrossing.state,
    )
    #expect(afterCrossing.state.isSnappedX)
    #expect(afterCrossing.didSnapX)
    #expect(afterCrossing.origin.x == targetOriginX)
  }

  @Test
  func `hides guides when not snapped`() {
    let engine = WindowSnapEngine()
    let rawFrame = CGRect(x: 40, y: 120, width: windowSize.width, height: windowSize.height)

    let result = engine.evaluate(
      rawFrame: rawFrame,
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )

    #expect(result.origin == rawFrame.origin)
    #expect(!result.state.isSnappedX)
    #expect(!result.state.isSnappedY)
    #expect(result.state.guideLeadingX == nil)
    #expect(result.state.guideTopY == nil)
  }

  @Test
  func `snaps top edge to spotlight anchor regardless of window height`() {
    let engine = WindowSnapEngine()
    let targetTopY = engine.defaultTopY(in: visibleFrame)

    let compactHeight: CGFloat = 80
    let expandedHeight: CGFloat = 420

    let compactRaw = CGRect(x: 100, y: (targetTopY + 9) - compactHeight, width: 640, height: compactHeight)
    let compactResult = engine.evaluate(
      rawFrame: compactRaw,
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )
    #expect(compactResult.origin.y + compactHeight == targetTopY)
    #expect(compactResult.state.isSnappedY)
    #expect(compactResult.state.guideLeadingX == nil)
    #expect(compactResult.state.guideTopY == targetTopY)
    #expect(compactResult.didSnapY)

    let expandedRaw = CGRect(x: 100, y: (targetTopY - 11) - expandedHeight, width: 640, height: expandedHeight)
    let expandedResult = engine.evaluate(
      rawFrame: expandedRaw,
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )
    #expect(expandedResult.origin.y + expandedHeight == targetTopY)
    #expect(expandedResult.state.isSnappedY)
    #expect(expandedResult.state.guideTopY == targetTopY)
    #expect(expandedResult.didSnapY)
  }

  @Test
  func `snaps both axes at default position with top-leading corner intersection guides`() {
    let engine = WindowSnapEngine()
    let defaultOrigin = engine.defaultOrigin(for: windowSize, in: visibleFrame)
    let rawFrame = CGRect(
      x: defaultOrigin.x - 8,
      y: defaultOrigin.y + 6,
      width: windowSize.width,
      height: windowSize.height,
    )

    let result = engine.evaluate(
      rawFrame: rawFrame,
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )

    #expect(result.origin == defaultOrigin)
    #expect(result.state.isSnappedX)
    #expect(result.state.isSnappedY)
    #expect(result.state.guideLeadingX == defaultOrigin.x)
    #expect(result.state.guideTopY == defaultOrigin.y + windowSize.height)
    #expect(result.didSnapX)
    #expect(result.didSnapY)
  }

  @Test
  func `resists through breakout well and smoothly catches up without jumping`() {
    let engine = WindowSnapEngine()
    let targetOriginX = visibleFrame.midX - (windowSize.width / 2)

    let engaged = engine.evaluate(
      rawFrame: CGRect(x: targetOriginX + 10, y: 200, width: windowSize.width, height: windowSize.height),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )
    #expect(engaged.state.isSnappedX)
    #expect(engaged.didSnapX)

    let resisted = engine.evaluate(
      rawFrame: CGRect(x: targetOriginX + 46, y: 200, width: windowSize.width, height: windowSize.height),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: engaged.state,
    )
    #expect(resisted.origin.x == targetOriginX)
    #expect(resisted.state.isSnappedX)
    #expect(!resisted.didSnapX)

    let justReleased = engine.evaluate(
      rawFrame: CGRect(x: targetOriginX + 52, y: 200, width: windowSize.width, height: windowSize.height),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: resisted.state,
    )
    #expect(!justReleased.state.isSnappedX)
    #expect(justReleased.state.isReleasingX)
    #expect(justReleased.state.guideLeadingX == nil)
    #expect(justReleased.origin.x > targetOriginX)
    #expect(justReleased.origin.x < targetOriginX + 10)

    let caughtUp = engine.evaluate(
      rawFrame: CGRect(x: targetOriginX + 96, y: 200, width: windowSize.width, height: windowSize.height),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: justReleased.state,
    )
    #expect(!caughtUp.state.isSnappedX)
    #expect(!caughtUp.state.isReleasingX)
    #expect(caughtUp.origin.x == targetOriginX + 96)
  }

  @Test
  func `modifier bypass releases active snaps and hides guides`() {
    let engine = WindowSnapEngine()
    let defaultOrigin = engine.defaultOrigin(for: windowSize, in: visibleFrame)

    let snapped = engine.evaluate(
      rawFrame: CGRect(origin: defaultOrigin, size: windowSize),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )
    #expect(snapped.state.isSnappedX)
    #expect(snapped.state.isSnappedY)

    let rawPoint = CGPoint(x: defaultOrigin.x + 5, y: defaultOrigin.y - 5)
    let bypassed = engine.evaluate(
      rawFrame: CGRect(origin: rawPoint, size: windowSize),
      visibleFrame: visibleFrame,
      isBypassed: true,
      previousState: snapped.state,
    )

    #expect(bypassed.origin == rawPoint)
    #expect(!bypassed.state.isSnappedX)
    #expect(!bypassed.state.isSnappedY)
    #expect(bypassed.state.guideLeadingX == nil)
    #expect(bypassed.state.guideTopY == nil)
    #expect(!bypassed.didSnapX)
    #expect(!bypassed.didSnapY)
  }

  @Test
  func `clamps top edge to visible frame maxY`() {
    let engine = WindowSnapEngine()
    let rawFrame = CGRect(
      x: 100,
      y: visibleFrame.maxY - windowSize.height + 50,
      width: windowSize.width,
      height: windowSize.height,
    )

    let result = engine.evaluate(
      rawFrame: rawFrame,
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )

    #expect(result.origin.y + windowSize.height == visibleFrame.maxY)
  }

  @Test
  func `handles multi-monitor negative coordinates and resets snap state across screens`() {
    let engine = WindowSnapEngine()
    let secondaryFrame = CGRect(x: -1920, y: -1080, width: 1920, height: 1055)
    let secondaryDefaultOrigin = engine.defaultOrigin(for: windowSize, in: secondaryFrame)

    let snappedOnPrimary = engine.evaluate(
      rawFrame: CGRect(origin: engine.defaultOrigin(for: windowSize, in: visibleFrame), size: windowSize),
      visibleFrame: visibleFrame,
      isBypassed: false,
      previousState: WindowSnapEngine.SnapState(),
    )
    #expect(snappedOnPrimary.state.isSnappedX)

    let outsideSnapInButInsideBreakOut = CGRect(
      x: secondaryDefaultOrigin.x + 24,
      y: secondaryDefaultOrigin.y,
      width: windowSize.width,
      height: windowSize.height,
    )
    let switchedScreen = engine.evaluate(
      rawFrame: outsideSnapInButInsideBreakOut,
      visibleFrame: secondaryFrame,
      isBypassed: false,
      previousState: snappedOnPrimary.state,
    )
    #expect(!switchedScreen.state.isSnappedX)
    #expect(switchedScreen.state.isSnappedY)
    #expect(switchedScreen.didSnapY)
    #expect(switchedScreen.origin.y == secondaryDefaultOrigin.y)
  }

  // MARK: Private

  private let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)
  private let windowSize = CGSize(width: 640, height: 300)

}
