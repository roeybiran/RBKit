import AppKit

open class FadingOverlayScrollView: OverlayScrollView {

  // MARK: Lifecycle

  public init(axis: Axis, frame frameRect: NSRect = .zero) {
    self.axis = axis
    super.init(frame: frameRect)
    wantsLayer = true
    switch axis {
    case .vertical:
      fadeMaskLayer.startPoint = CGPoint(x: 0.5, y: 0)
      fadeMaskLayer.endPoint = CGPoint(x: 0.5, y: 1)

    case .horizontal:
      fadeMaskLayer.startPoint = CGPoint(x: 0, y: 0.5)
      fadeMaskLayer.endPoint = CGPoint(x: 1, y: 0.5)
    }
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

  public enum Axis: Sendable {
    case vertical
    case horizontal
  }

  public let axis: Axis

  public var fadeLength = DEFAULT_FADE_LENGTH {
    didSet {
      guard fadeLength != oldValue else { return }
      updateFadeMask()
    }
  }

  // MARK: Private

  private static let DEFAULT_FADE_LENGTH: CGFloat = 32
  private static let MAX_FADE_FRACTION: CGFloat = 0.5
  private static let OPAQUE_MASK_COLOR = CGColor(gray: 0, alpha: 1)
  private static let CLEAR_MASK_COLOR = CGColor(gray: 0, alpha: 0)

  private let fadeMaskLayer = CAGradientLayer()
  private var lastBounds = CGRect.zero
  private var lastFadeFraction: CGFloat = -1
  private var lastLeadingAlphaByte: UInt8 = 255
  private var lastTrailingAlphaByte: UInt8 = 255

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
    guard let documentView, fadeLength > 0 else {
      setMaskLayer(nil)
      return
    }

    let visibleRect = contentView.documentVisibleRect
    let dimension: CGFloat
    let leadingOverflow: CGFloat
    let trailingOverflow: CGFloat

    switch axis {
    case .vertical:
      dimension = bounds.height
      leadingOverflow = max(0, visibleRect.minY)
      trailingOverflow = max(0, documentView.frame.height - visibleRect.maxY)

    case .horizontal:
      dimension = bounds.width
      leadingOverflow = max(0, visibleRect.minX)
      trailingOverflow = max(0, documentView.frame.width - visibleRect.maxX)
    }

    guard dimension > 0 else {
      setMaskLayer(nil)
      return
    }

    let leadingProgress = min(1, leadingOverflow / fadeLength)
    let trailingProgress = min(1, trailingOverflow / fadeLength)

    let leadingAlphaByte = UInt8(((1 - leadingProgress) * 255).rounded())
    let trailingAlphaByte = UInt8(((1 - trailingProgress) * 255).rounded())

    guard leadingAlphaByte < 255 || trailingAlphaByte < 255 else {
      setMaskLayer(nil)
      return
    }

    if bounds != lastBounds {
      lastBounds = bounds
      fadeMaskLayer.frame = bounds
    }

    let fadeFraction = min(fadeLength / dimension, Self.MAX_FADE_FRACTION)
    if fadeFraction != lastFadeFraction {
      lastFadeFraction = fadeFraction
      fadeMaskLayer.locations = [
        0,
        NSNumber(value: Double(fadeFraction)),
        NSNumber(value: Double(1 - fadeFraction)),
        1,
      ]
    }

    if leadingAlphaByte != lastLeadingAlphaByte || trailingAlphaByte != lastTrailingAlphaByte {
      lastLeadingAlphaByte = leadingAlphaByte
      lastTrailingAlphaByte = trailingAlphaByte
      fadeMaskLayer.colors = [
        Self.maskColor(alphaByte: leadingAlphaByte),
        Self.OPAQUE_MASK_COLOR,
        Self.OPAQUE_MASK_COLOR,
        Self.maskColor(alphaByte: trailingAlphaByte),
      ]
    }

    setMaskLayer(fadeMaskLayer)
  }
}
