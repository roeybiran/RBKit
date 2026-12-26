import Dependencies
import Foundation
import Sharing

@MainActor
struct CommandPalettePanelManager {

  // MARK: Internal

  @Dependency(\.preferredScreenClient) var preferredScreenClient
  @Dependency(\.screenClient) var screenClient

  func savePosition(frame: CGRect, screen: Screen) {
    let visibleFrame = screen.visibleFrame
    guard visibleFrame.width > 0, visibleFrame.height > 0 else {
      return
    }

    let xFraction = clamp(
      min: 0,
      ideal: (frame.midX - visibleFrame.minX) / visibleFrame.width,
      max: 1,
    )
    let yFraction = clamp(
      min: 0,
      ideal: (visibleFrame.maxY - frame.maxY) / visibleFrame.height,
      max: 1,
    )

    $windowOriginXFraction.withLock {
      $0 = xFraction
    }
    $windowOriginYFraction.withLock {
      $0 = yFraction
    }
  }

  func clearSavedPosition() {
    $windowOriginXFraction.withLock { $0 = nil }
    $windowOriginYFraction.withLock { $0 = nil }
  }

  func topLeftPoint(for frame: CGRect) -> CGPoint? {
    guard let targetScreen = preferredScreenClient.preferredScreen() else {
      return nil
    }
    return topLeftPoint(for: frame, on: targetScreen)
  }

  func topLeftPoint(for frame: CGRect, on screen: Screen) -> CGPoint? {
    let visibleFrame = screen.visibleFrame
    guard visibleFrame.width > 0, visibleFrame.height > 0 else {
      return nil
    }

    guard let xFraction = windowOriginXFraction, let yFraction = windowOriginYFraction else {
      let origin = defaultOrigin(for: frame.size, in: visibleFrame)
      return CGPoint(x: origin.x, y: origin.y + frame.height)
    }

    let rawX = (visibleFrame.minX + (visibleFrame.width * xFraction)) - (frame.width / 2)
    let rawY = visibleFrame.maxY - (visibleFrame.height * yFraction)

    let maxX = max(visibleFrame.minX, visibleFrame.maxX - frame.width)
    let finalX = clamp(min: visibleFrame.minX, ideal: rawX, max: maxX)

    let minTopY = min(visibleFrame.maxY, visibleFrame.minY + frame.height)
    let finalY = clamp(min: minTopY, ideal: rawY, max: visibleFrame.maxY)

    return CGPoint(x: finalX, y: finalY)
  }

  func topLeftPointIfStranded(for frame: CGRect) -> CGPoint? {
    let screens = screenClient.screens()
    guard
      !screens.contains(where: { $0.visibleFrame.contains(frame) }),
      let screen = screens.first(where: { $0.visibleFrame.intersects(frame) }) ?? screens.first
    else {
      return nil
    }
    return topLeftPoint(for: frame, on: screen)
  }

  mutating func beginDrag(frame: CGRect, mouseLocation: CGPoint) {
    dragState = DragState(
      startMouseLocation: mouseLocation,
      startTopLeft: CGPoint(x: frame.minX, y: frame.maxY),
    )
  }

  mutating func updateDrag(
    mouseLocation: CGPoint,
    windowSize: CGSize,
    fallbackVisibleFrame: CGRect?,
    isBypassed: Bool,
  ) -> SnapResult? {
    guard var drag = dragState else { return nil }
    defer { dragState = drag }

    let deltaX = mouseLocation.x - drag.startMouseLocation.x
    let deltaY = mouseLocation.y - drag.startMouseLocation.y
    if !drag.isDragging {
      guard hypot(deltaX, deltaY) > dragSlop else { return nil }
      drag.isDragging = true
    }

    let rawOrigin = CGPoint(
      x: drag.startTopLeft.x + deltaX,
      y: drag.startTopLeft.y + deltaY - windowSize.height,
    )
    let visibleFrame =
      screenClient.screens().first { $0.frame.contains(mouseLocation) }?.visibleFrame
        ?? fallbackVisibleFrame
    guard let visibleFrame else {
      drag.snapState = SnapState()
      return SnapResult(
        origin: rawOrigin,
        state: drag.snapState,
        didSnapX: false,
        didSnapY: false,
      )
    }

    let result = evaluateSnap(
      rawFrame: CGRect(origin: rawOrigin, size: windowSize),
      visibleFrame: visibleFrame,
      isBypassed: isBypassed,
      previousState: drag.snapState,
    )
    drag.snapState = result.state
    return result
  }

  mutating func endDrag() {
    dragState = nil
  }

  // MARK: Private

  private struct DragState {
    let startMouseLocation: CGPoint
    let startTopLeft: CGPoint
    var isDragging = false
    var snapState = SnapState()
  }

  private let dragSlop: CGFloat = 3
  private let snapInThreshold: CGFloat = 18
  private let breakOutThreshold: CGFloat = 48
  private let releaseRampDistance: CGFloat = 48
  private let maxCrossingStep: CGFloat = 180
  private let defaultTopYFraction: CGFloat = 0.2

  private var dragState: DragState?

  @Shared(.commandPaletteOriginXFraction) private var windowOriginXFraction: Double? = nil
  @Shared(.commandPaletteOriginYFraction) private var windowOriginYFraction: Double? = nil

  private func defaultTopY(in visibleFrame: CGRect) -> CGFloat {
    visibleFrame.maxY - (visibleFrame.height * defaultTopYFraction)
  }

  private func defaultOrigin(for windowSize: CGSize, in visibleFrame: CGRect) -> CGPoint {
    let originX = max(visibleFrame.minX, visibleFrame.midX - (windowSize.width / 2))
    let minTopY = min(visibleFrame.maxY, visibleFrame.minY + windowSize.height)
    let topY = max(minTopY, min(defaultTopY(in: visibleFrame), visibleFrame.maxY))
    let originY = topY - windowSize.height
    return CGPoint(x: originX, y: originY)
  }

  private func evaluateSnap(
    rawFrame: CGRect,
    visibleFrame: CGRect,
    isBypassed: Bool,
    previousState: SnapState,
  ) -> SnapResult {
    let clampedRawTopY = min(rawFrame.maxY, visibleFrame.maxY)
    if isBypassed {
      return SnapResult(
        origin: CGPoint(x: rawFrame.origin.x, y: clampedRawTopY - rawFrame.height),
        state: SnapState(
          screenFrame: visibleFrame,
          previousRawMidX: rawFrame.midX,
          previousRawTopY: clampedRawTopY,
        ),
        didSnapX: false,
        didSnapY: false,
      )
    }

    let sameScreen = previousState.screenFrame == visibleFrame

    let targetMidX = visibleFrame.midX
    let xAxis = evaluateAxis(
      rawValue: rawFrame.midX,
      previousRawValue: sameScreen ? previousState.previousRawMidX : nil,
      target: targetMidX,
      wasSnapped: sameScreen && previousState.isSnappedX,
      wasReleasing: sameScreen && previousState.isReleasingX,
    )
    let originX = xAxis.value - (rawFrame.width / 2)

    let targetTopY = defaultTopY(in: visibleFrame)
    let yAxis = evaluateAxis(
      rawValue: clampedRawTopY,
      previousRawValue: sameScreen ? previousState.previousRawTopY : nil,
      target: targetTopY,
      wasSnapped: sameScreen && previousState.isSnappedY,
      wasReleasing: sameScreen && previousState.isReleasingY,
    )
    let originY = min(yAxis.value, visibleFrame.maxY) - rawFrame.height

    let targetLeadingX = targetMidX - (rawFrame.width / 2)
    let state = SnapState(
      screenFrame: visibleFrame,
      isSnappedX: xAxis.isSnapped,
      isSnappedY: yAxis.isSnapped,
      isReleasingX: xAxis.isReleasing,
      isReleasingY: yAxis.isReleasing,
      previousRawMidX: rawFrame.midX,
      previousRawTopY: clampedRawTopY,
      guideLeadingX: xAxis.isSnapped ? targetLeadingX : nil,
      guideTopY: yAxis.isSnapped ? targetTopY : nil,
    )

    return SnapResult(
      origin: CGPoint(x: originX, y: originY),
      state: state,
      didSnapX: xAxis.didSnap,
      didSnapY: yAxis.didSnap,
    )
  }

  private func evaluateAxis(
    rawValue: CGFloat,
    previousRawValue: CGFloat?,
    target: CGFloat,
    wasSnapped: Bool,
    wasReleasing: Bool,
  ) -> (value: CGFloat, isSnapped: Bool, isReleasing: Bool, didSnap: Bool) {
    let delta = rawValue - target
    let absDelta = abs(delta)

    if wasSnapped {
      if absDelta <= breakOutThreshold {
        return (target, true, false, false)
      }
      return releaseValue(rawValue: rawValue, target: target, delta: delta)
    }

    let crossedLine: Bool =
      if let previousRawValue {
        (previousRawValue - target) * delta < 0
          && abs(rawValue - previousRawValue) <= maxCrossingStep
          && absDelta <= breakOutThreshold
      } else {
        false
      }

    if absDelta <= snapInThreshold || crossedLine {
      return (target, true, false, true)
    }

    if wasReleasing {
      return releaseValue(rawValue: rawValue, target: target, delta: delta)
    }

    return (rawValue, false, false, false)
  }

  private func releaseValue(
    rawValue: CGFloat,
    target: CGFloat,
    delta: CGFloat,
  ) -> (value: CGFloat, isSnapped: Bool, isReleasing: Bool, didSnap: Bool) {
    let absDelta = abs(delta)
    let rampEnd = breakOutThreshold + releaseRampDistance
    guard releaseRampDistance > 0, absDelta < rampEnd else {
      return (rawValue, false, false, false)
    }

    let overshoot = max(0, absDelta - breakOutThreshold)
    let progress = overshoot / releaseRampDistance
    let easedDistance = overshoot + (breakOutThreshold * progress * progress)
    let sign: CGFloat = delta >= 0 ? 1 : -1
    return (target + (sign * easedDistance), false, true, false)
  }

}
