import AppKit

open class FadingOverlayScrollView: OverlayScrollView {

  // MARK: Lifecycle

  public override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    fadeMaskLayer.startPoint = CGPoint(x: 0.5, y: 0)
    fadeMaskLayer.endPoint = CGPoint(x: 0.5, y: 1)
    fadeMaskLayer.actions = [
      "bounds": NSNull(),
      "position": NSNull(),
      "colors": NSNull(),
      "locations": NSNull(),
    ]
  }

  @available(*, unavailable)
  public required init?(coder _: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: Open

  open override var documentView: NSView? {
    didSet {
      updateFadeMask()
    }
  }

  open override func reflectScrolledClipView(_ cView: NSClipView) {
    super.reflectScrolledClipView(cView)
    if cView === contentView {
      updateFadeMask()
    }
  }

  open override func layout() {
    super.layout()
    updateFadeMask()
  }

  // MARK: Public

  public var fadeHeight = DEFAULT_FADE_HEIGHT {
    didSet {
      guard fadeHeight != oldValue else { return }
      updateFadeMask()
    }
  }

  // MARK: Private

  private static let DEFAULT_FADE_HEIGHT: CGFloat = 32
  private static let MAX_FADE_FRACTION: CGFloat = 0.5
  private static let OPAQUE_MASK_COLOR = CGColor(gray: 0, alpha: 1)
  private static let CLEAR_MASK_COLOR = CGColor(gray: 0, alpha: 0)

  private let fadeMaskLayer = CAGradientLayer()
  private var lastBounds = CGRect.zero
  private var lastFadeFraction: CGFloat = -1
  private var lastTopAlphaByte: UInt8 = 255
  private var lastBottomAlphaByte: UInt8 = 255

  private static func maskColor(alphaByte: UInt8) -> CGColor {
    switch alphaByte {
    case 0:
      CLEAR_MASK_COLOR
    case 255:
      OPAQUE_MASK_COLOR
    default:
      CGColor(gray: 0, alpha: CGFloat(alphaByte) / 255)
    }
  }

  private func setMaskLayer(_ mask: CALayer?) {
    guard layer?.mask !== mask else { return }
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    layer?.mask = mask
    CATransaction.commit()
  }

  private func updateFadeMask() {
    guard
      let documentView,
      bounds.height > 0,
      fadeHeight > 0
    else {
      setMaskLayer(nil)
      return
    }

    let visibleRect = contentView.documentVisibleRect
    let documentHeight = documentView.frame.height
    let topOverflow = max(0, visibleRect.minY)
    let bottomOverflow = max(0, documentHeight - visibleRect.maxY)

    let topProgress = min(1, topOverflow / fadeHeight)
    let bottomProgress = min(1, bottomOverflow / fadeHeight)

    let topAlphaByte = UInt8(((1 - topProgress) * 255).rounded())
    let bottomAlphaByte = UInt8(((1 - bottomProgress) * 255).rounded())

    guard topAlphaByte < 255 || bottomAlphaByte < 255 else {
      setMaskLayer(nil)
      return
    }

    if bounds != lastBounds {
      lastBounds = bounds
      fadeMaskLayer.frame = bounds
    }

    let fadeFraction = min(fadeHeight / bounds.height, Self.MAX_FADE_FRACTION)
    if fadeFraction != lastFadeFraction {
      lastFadeFraction = fadeFraction
      fadeMaskLayer.locations = [
        0,
        NSNumber(value: Double(fadeFraction)),
        NSNumber(value: Double(1 - fadeFraction)),
        1,
      ]
    }

    if topAlphaByte != lastTopAlphaByte || bottomAlphaByte != lastBottomAlphaByte {
      lastTopAlphaByte = topAlphaByte
      lastBottomAlphaByte = bottomAlphaByte
      fadeMaskLayer.colors = [
        Self.maskColor(alphaByte: topAlphaByte),
        Self.OPAQUE_MASK_COLOR,
        Self.OPAQUE_MASK_COLOR,
        Self.maskColor(alphaByte: bottomAlphaByte),
      ]
    }

    setMaskLayer(fadeMaskLayer)
  }
}
