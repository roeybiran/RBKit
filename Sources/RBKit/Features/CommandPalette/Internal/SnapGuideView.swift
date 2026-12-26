import AppKit
import QuartzCore

final class SnapGuideView: NSView {

  // MARK: Lifecycle

  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    for lineLayer in [leadingLineLayer, topLineLayer] {
      lineLayer.fillColor = nil
      lineLayer.lineWidth = lineThickness
      lineLayer.lineDashPattern = [6, 6]
      lineLayer.opacity = 0
      layer?.addSublayer(lineLayer)
    }
    applyColors()
  }

  @available(*, unavailable)
  required init?(coder _: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: Internal

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    applyColors()
  }

  func update(
    leadingX: CGFloat?,
    topY: CGFloat?,
    reduceMotion: Bool,
  ) {
    applyColors()

    CATransaction.begin()
    CATransaction.setDisableActions(true)
    leadingLineLayer.frame = bounds
    topLineLayer.frame = bounds
    if let leadingX {
      leadingLineLayer.path = makeVerticalPath(at: leadingX)
    }
    if let topY {
      topLineLayer.path = makeHorizontalPath(at: topY)
    }
    CATransaction.commit()

    setOpacity(leadingX != nil ? 1 : 0, on: leadingLineLayer, reduceMotion: reduceMotion)
    setOpacity(topY != nil ? 1 : 0, on: topLineLayer, reduceMotion: reduceMotion)
  }

  func clear(reduceMotion: Bool) {
    setOpacity(0, on: leadingLineLayer, reduceMotion: reduceMotion)
    setOpacity(0, on: topLineLayer, reduceMotion: reduceMotion)
  }

  // MARK: Private

  private let lineThickness: CGFloat = 1.5
  private let leadingLineLayer = CAShapeLayer()
  private let topLineLayer = CAShapeLayer()

  private func makeVerticalPath(at x: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: x, y: 0))
    path.addLine(to: CGPoint(x: x, y: bounds.height))
    return path
  }

  private func makeHorizontalPath(at y: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: 0, y: y))
    path.addLine(to: CGPoint(x: bounds.width, y: y))
    return path
  }

  private func applyColors() {
    effectiveAppearance.performAsCurrentDrawingAppearance {
      let color = NSColor.controlAccentColor.withAlphaComponent(0.85).cgColor
      leadingLineLayer.strokeColor = color
      topLineLayer.strokeColor = color
    }
  }

  private func setOpacity(_ opacity: Float, on lineLayer: CALayer, reduceMotion: Bool) {
    CATransaction.begin()
    CATransaction.setDisableActions(reduceMotion)
    CATransaction.setAnimationDuration(0.12)
    lineLayer.opacity = opacity
    CATransaction.commit()
  }
}
