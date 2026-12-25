import AppKit
import QuartzCore

// MARK: - SnapGuideOverlayWindow

final class SnapGuideOverlayWindow: NSWindow {

  // MARK: Lifecycle

  init() {
    super.init(
      contentRect: .zero,
      styleMask: [.borderless],
      backing: .buffered,
      defer: false,
    )
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    ignoresMouseEvents = true
    isReleasedWhenClosed = false
    level = .floating
    collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    contentView = guideView
  }

  // MARK: Internal

  func update(
    state: WindowSnapEngine.SnapState,
    relativeTo parentWindow: NSWindow,
    reduceMotion: Bool,
  ) {
    guard
      let screenFrame = state.screenFrame,
      state.guideLeadingX != nil || state.guideTopY != nil
    else {
      dismiss(reduceMotion: reduceMotion)
      return
    }

    dismissGeneration += 1
    if frame != screenFrame {
      setFrame(screenFrame, display: false)
    }

    let localLeadingX = state.guideLeadingX.map { $0 - screenFrame.minX }
    let localTopY = state.guideTopY.map { $0 - screenFrame.minY }

    if !isVisible {
      alphaValue = 1
      order(.above, relativeTo: parentWindow.windowNumber)
    } else if alphaValue < 1 {
      alphaValue = 1
    }

    guideView.update(
      leadingX: localLeadingX,
      topY: localTopY,
      reduceMotion: reduceMotion,
    )
  }

  func dismiss(reduceMotion: Bool) {
    guard isVisible else { return }
    dismissGeneration += 1
    let generation = dismissGeneration

    if reduceMotion {
      guideView.clear(reduceMotion: true)
      orderOut(nil)
      return
    }

    guideView.clear(reduceMotion: false)
    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.12
      animator().alphaValue = 0
    } completionHandler: { [weak self] in
      MainActor.assumeIsolated {
        guard let self, self.dismissGeneration == generation else { return }
        self.orderOut(nil)
        self.alphaValue = 1
      }
    }
  }

  // MARK: Private

  private let guideView = SnapGuideView()
  private var dismissGeneration = 0
}

// MARK: - SnapGuideView

private final class SnapGuideView: NSView {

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
    let color = NSColor.controlAccentColor.withAlphaComponent(0.85).cgColor
    leadingLineLayer.strokeColor = color
    topLineLayer.strokeColor = color
  }

  private func setOpacity(_ opacity: Float, on lineLayer: CALayer, reduceMotion: Bool) {
    CATransaction.begin()
    CATransaction.setDisableActions(reduceMotion)
    CATransaction.setAnimationDuration(0.12)
    lineLayer.opacity = opacity
    CATransaction.commit()
  }
}
