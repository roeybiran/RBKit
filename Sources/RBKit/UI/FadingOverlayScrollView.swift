import AppKit

// MARK: - FadingOverlayScrollView

open class FadingOverlayScrollView: OverlayScrollView {

  // MARK: Lifecycle

  public override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    fadeMaskLayer.startPoint = CGPoint(x: 0.5, y: 0)
    fadeMaskLayer.endPoint = CGPoint(x: 0.5, y: 1)

    contentView.postsBoundsChangedNotifications = true
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleScrollOrFrameChange),
      name: NSView.boundsDidChangeNotification,
      object: contentView,
    )
  }

  @available(*, unavailable)
  public required init?(coder _: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  // MARK: Public

  public var fadeHeight = DEFAULT_FADE_HEIGHT {
    didSet {
      updateFadeMask()
    }
  }

  public override var documentView: NSView? {
    didSet {
      if let oldValue {
        NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: oldValue)
      }
      if let documentView {
        documentView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(
          self,
          selector: #selector(handleScrollOrFrameChange),
          name: NSView.frameDidChangeNotification,
          object: documentView,
        )
      }
      updateFadeMask()
    }
  }

  public override func layout() {
    super.layout()
    updateFadeMask()
  }

  // MARK: Private

  private struct FadeMaskState: Equatable {
    let bounds: CGRect
    let topProgress: CGFloat
    let bottomProgress: CGFloat
  }

  private static let DEFAULT_FADE_HEIGHT: CGFloat = 32
  private static let FADE_VISIBILITY_THRESHOLD: CGFloat = 0.001
  private static let MAX_FADE_FRACTION: CGFloat = 0.5

  private let fadeMaskLayer = CAGradientLayer()
  private var lastFadeMaskState: FadeMaskState?

  @objc
  private func handleScrollOrFrameChange(_: Notification) {
    updateFadeMask()
  }

  private func updateFadeMask() {
    guard
      let documentView,
      bounds.height > 0,
      fadeHeight > 0
    else {
      if lastFadeMaskState != nil || layer?.mask != nil {
        lastFadeMaskState = nil
        layer?.mask = nil
      }
      return
    }

    let visibleRect = contentView.documentVisibleRect
    let documentHeight = documentView.frame.height
    let topOverflow = max(0, visibleRect.minY)
    let bottomOverflow = max(0, documentHeight - visibleRect.maxY)

    let topProgress = min(1, topOverflow / fadeHeight)
    let bottomProgress = min(1, bottomOverflow / fadeHeight)

    guard topProgress > Self.FADE_VISIBILITY_THRESHOLD || bottomProgress > Self.FADE_VISIBILITY_THRESHOLD else {
      if lastFadeMaskState != nil || layer?.mask != nil {
        lastFadeMaskState = nil
        layer?.mask = nil
      }
      return
    }

    let state = FadeMaskState(bounds: bounds, topProgress: topProgress, bottomProgress: bottomProgress)
    if state == lastFadeMaskState, layer?.mask === fadeMaskLayer {
      return
    }
    lastFadeMaskState = state

    let fadeFraction = min(fadeHeight / bounds.height, Self.MAX_FADE_FRACTION)
    let topEdgeAlpha = 1 - topProgress
    let bottomEdgeAlpha = 1 - bottomProgress

    CATransaction.begin()
    CATransaction.setDisableActions(true)
    fadeMaskLayer.frame = bounds
    fadeMaskLayer.colors = [
      NSColor.black.withAlphaComponent(topEdgeAlpha).cgColor,
      NSColor.black.cgColor,
      NSColor.black.cgColor,
      NSColor.black.withAlphaComponent(bottomEdgeAlpha).cgColor,
    ]
    fadeMaskLayer.locations = [
      0,
      NSNumber(value: Double(fadeFraction)),
      NSNumber(value: Double(1 - fadeFraction)),
      1,
    ]
    if layer?.mask !== fadeMaskLayer {
      layer?.mask = fadeMaskLayer
    }
    CATransaction.commit()
  }
}
