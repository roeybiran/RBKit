import CoreGraphics

nonisolated struct WindowSnapEngine: Equatable, Sendable {

  // MARK: Internal

  nonisolated struct SnapState: Equatable, Sendable {
    var screenFrame: CGRect?
    var isSnappedX = false
    var isSnappedY = false
    var isReleasingX = false
    var isReleasingY = false
    var previousRawMidX: CGFloat?
    var previousRawTopY: CGFloat?
    var guideLeadingX: CGFloat?
    var guideTopY: CGFloat?
  }

  nonisolated struct SnapResult: Equatable, Sendable {
    var origin: CGPoint
    var state: SnapState
    var didSnapX: Bool
    var didSnapY: Bool
  }

  var snapInThreshold: CGFloat = 18
  var breakOutThreshold: CGFloat = 48
  var releaseRampDistance: CGFloat = 48
  var maxCrossingStep: CGFloat = 180
  var defaultTopYFraction: CGFloat = 0.2

  func defaultTopY(in visibleFrame: CGRect) -> CGFloat {
    visibleFrame.maxY - (visibleFrame.height * defaultTopYFraction)
  }

  func defaultOrigin(for windowSize: CGSize, in visibleFrame: CGRect) -> CGPoint {
    let originX = max(visibleFrame.minX, visibleFrame.midX - (windowSize.width / 2))
    let minTopY = min(visibleFrame.maxY, visibleFrame.minY + windowSize.height)
    let topY = max(minTopY, min(defaultTopY(in: visibleFrame), visibleFrame.maxY))
    let originY = topY - windowSize.height
    return CGPoint(x: originX, y: originY)
  }

  func evaluate(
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

  // MARK: Private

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
