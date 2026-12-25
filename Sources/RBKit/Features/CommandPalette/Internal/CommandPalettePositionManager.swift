import Dependencies
import Foundation
import Sharing

@MainActor
struct CommandPalettePositionManager {

  // MARK: Internal

  @Dependency(\.preferredScreenClient) var preferredScreenClient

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

    let rawX: CGFloat
    let rawY: CGFloat

    if let xFraction = windowOriginXFraction, let yFraction = windowOriginYFraction {
      rawX = (visibleFrame.minX + (visibleFrame.width * xFraction)) - (frame.width / 2)
      rawY = visibleFrame.maxY - (visibleFrame.height * yFraction)
    } else {
      rawX = visibleFrame.midX - (frame.width / 2)
      rawY = visibleFrame.maxY - (visibleFrame.height * 0.2)
    }

    let maxX = max(visibleFrame.minX, visibleFrame.maxX - frame.width)
    let finalX = clamp(min: visibleFrame.minX, ideal: rawX, max: maxX)

    let minTopY = min(visibleFrame.maxY, visibleFrame.minY + frame.height)
    let finalY = clamp(min: minTopY, ideal: rawY, max: visibleFrame.maxY)

    return CGPoint(x: finalX, y: finalY)
  }

  // MARK: Private

  @Shared(.commandPaletteOriginXFraction) private var windowOriginXFraction: Double? = nil
  @Shared(.commandPaletteOriginYFraction) private var windowOriginYFraction: Double? = nil

}
